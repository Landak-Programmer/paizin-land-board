//go:build uicheck

// Package uicheck exercises the exported game without a deployment or a saved database.
package uicheck

import (
	"bufio"
	"context"
	"crypto/sha256"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/server"
	"paizin.land/board/internal/store"
)

func check(t *testing.T, err error) {
	t.Helper()
	if err != nil {
		t.Fatal(err)
	}
}

// Use the same explicit host start as the lobby.
func fixture(t *testing.T) (*httptest.Server, []string) {
	db, err := store.Open(filepath.Join(t.TempDir(), "game.sqlite"))
	check(t, err)
	t.Cleanup(func() { db.Close() })
	check(t, db.ProvisionLocationKinds())
	check(t, db.ProvisionLocations(store.DefaultLocations()))
	check(t, db.ProvisionPlayerChoices(store.DefaultPlayerChoices()))
	for _, cards := range [][]store.Card{store.DefaultActionCards(), store.DefaultHeroineCards(), store.DefaultGlobalCards()} {
		check(t, db.ProvisionActionCards(cards))
	}
	mux := http.NewServeMux()
	mux.Handle("/api/", server.Handler(db, engine.Rules{StartingReputation: 50, RequireGlobalCalendar: true}))
	mux.Handle("/", http.FileServer(http.Dir("../../web")))
	ts := httptest.NewTLSServer(mux)
	t.Cleanup(ts.Close)

	path := "/api/rooms"
	var tokens []string
	for _, name := range []string{"Ada", "Bea", "Cam", "Dee"} {
		token, err := db.Account("create", name)
		check(t, err)
		tokens = append(tokens, token)
		req, err := http.NewRequest("POST", ts.URL+path, nil)
		check(t, err)
		req.Header.Set("Authorization", "Bearer "+token)
		res, err := ts.Client().Do(req)
		check(t, err)
		var result struct{ Room string }
		err = json.NewDecoder(res.Body).Decode(&result)
		res.Body.Close()
		if res.StatusCode != http.StatusOK || err != nil || result.Room == "" {
			t.Fatalf("fixture seat %d: %s", len(tokens), res.Status)
		}
		path = "/api/rooms/" + result.Room + "/join"
	}
	req, err := http.NewRequest("POST", ts.URL+strings.TrimSuffix(path, "join")+"start", nil)
	check(t, err)
	req.Header.Set("Authorization", "Bearer "+tokens[0])
	res, err := ts.Client().Do(req)
	check(t, err)
	res.Body.Close()
	if res.StatusCode != 200 {
		t.Fatal("host start failed", res.Status)
	}
	return ts, tokens
}

type params = map[string]any

// Use Chrome's private DevTools pipe. No shared browser, debugging port or profile.
type browser struct {
	t       *testing.T
	in      *os.File
	out     *bufio.Reader
	id      int
	session string
	lobby   bool
	view    struct {
		Actor   int
		Phase   string
		Players []json.RawMessage
	}
}

func launch(t *testing.T, ts *httptest.Server) *browser {
	chrome := os.Getenv("CHROME")
	if chrome == "" {
		chrome = "chromium"
	}
	// Trust just the Go test server key in this disposable profile.
	key := sha256.Sum256(ts.Certificate().RawSubjectPublicKeyInfo)
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Minute)
	t.Cleanup(cancel)
	cmd := exec.CommandContext(ctx, chrome, "--headless", "--no-first-run", "--no-default-browser-check",
		"--user-data-dir="+t.TempDir(), "--remote-debugging-pipe",
		"--ignore-certificate-errors-spki-list="+base64.StdEncoding.EncodeToString(key[:]), "about:blank")
	read, in, err := os.Pipe()
	check(t, err)
	out, write, err := os.Pipe()
	check(t, err)
	cmd.ExtraFiles = []*os.File{read, write}
	err = cmd.Start()
	read.Close()
	write.Close()
	t.Cleanup(func() {
		in.Close()
		out.Close()
		if cmd.Process != nil {
			cmd.Wait()
		}
	})
	check(t, err)
	b := &browser{t: t, in: in, out: bufio.NewReader(out)}
	target := b.call("Target.createTarget", params{"url": "about:blank"})
	session := b.call("Target.attachToTarget", params{"targetId": target["targetId"], "flatten": true})
	b.session = session["sessionId"].(string)
	b.call("Network.enable", params{})
	b.call("Runtime.enable", params{})
	b.call("Page.bringToFront", params{})
	return b
}

func (b *browser) call(method string, args params) params {
	b.t.Helper()
	b.id++
	req := params{"id": b.id, "method": method, "params": args}
	if b.session != "" {
		req["sessionId"] = b.session
	}
	data, err := json.Marshal(req)
	check(b.t, err)
	_, err = b.in.Write(append(data, 0))
	check(b.t, err)
	for {
		line, err := b.out.ReadBytes(0)
		check(b.t, err)
		var msg struct {
			ID     int
			Method string
			Error  *struct{ Code int }
			Result params
			Params struct {
				Type     string
				Response struct {
					URL, PayloadData string
					Status           int
				}
			}
		}
		check(b.t, json.Unmarshal(line[:len(line)-1], &msg))
		// Never print protocol traffic. It includes the temporary login.
		r := msg.Params.Response
		switch msg.Method {
		case "Runtime.exceptionThrown":
			b.t.Error("uncaught exception in exported client")
		case "Runtime.consoleAPICalled":
			if !b.t.Failed() && msg.Params.Type == "error" && strings.Contains(string(line), "ERROR:") {
				b.t.Errorf("Godot reported a runtime error during %q", b.view.Phase)
			}
		case "Network.responseReceived":
			if strings.Contains(r.URL, "/api/") && r.Status >= 400 {
				b.t.Fatalf("browser API request failed with HTTP %d", r.Status)
			}
			if strings.HasSuffix(r.URL, "/api/games") && r.Status == 200 {
				b.lobby = true
			}
		case "Network.webSocketFrameReceived":
			check(b.t, json.Unmarshal([]byte(r.PayloadData), &b.view))
		}
		if msg.ID == b.id {
			if msg.Error != nil {
				b.t.Fatalf("%s failed (%d)", method, msg.Error.Code)
			}
			return msg.Result
		}
	}
}

func (b *browser) size(w, h int) {
	b.call("Emulation.setDeviceMetricsOverride", params{"width": w, "height": h, "mobile": false, "deviceScaleFactor": 1})
}

func (b *browser) click(x, y int) {
	for _, kind := range []string{"mousePressed", "mouseReleased"} {
		b.call("Input.dispatchMouseEvent", params{"type": kind, "x": x, "y": y, "button": "left", "clickCount": 1})
	}
}

func (b *browser) capture(path string) {
	img := b.call("Page.captureScreenshot", params{"format": "png"})
	png, err := base64.StdEncoding.DecodeString(img["data"].(string))
	check(b.t, err)
	check(b.t, os.WriteFile(path, png, 0600))
}

func (b *browser) wait(stage string, ready func() bool) {
	for deadline := time.Now().Add(20 * time.Second); time.Now().Before(deadline); {
		time.Sleep(250 * time.Millisecond)
		b.call("Page.getLayoutMetrics", params{})
		if ready() {
			time.Sleep(750 * time.Millisecond)
			return
		}
	}
	b.t.Fatalf("timed out waiting for %s", stage)
}

func TestExport(t *testing.T) {
	_, err := os.Stat("../../web/index.html")
	check(t, err)
	ts, tokens := fixture(t)
	dir, err := os.MkdirTemp("", "paizin-captures-")
	check(t, err)
	t.Log("Review captures in", dir)
	b := launch(t, ts)
	b.openRoom(ts.URL, tokens[0], 0, dir)
	b.click(118, 135) // High Roller
	time.Sleep(400 * time.Millisecond)
	b.capture(filepath.Join(dir, "high-roller.png"))
	b.click(242, 135) // One and Only
	for _, size := range [][2]int{{360, 640}, {540, 760}, {844, 390}, {1280, 800}} {
		w, h := size[0], size[1]
		b.size(w, h)
		time.Sleep(500 * time.Millisecond)
		b.capture(filepath.Join(dir, fmt.Sprintf("setup-%dx%d.png", w, h)))
	}
}

func (b *browser) checkDisclosure(want bool) {
	b.t.Helper()
	r := b.call("Runtime.evaluate", params{"expression": "localStorage.getItem('paizin.aiAssets')"})
	value := r["result"].(map[string]any)["value"]
	if want && value != "1" || !want && value != nil {
		b.t.Fatalf("unexpected AI disclosure preference, want accepted=%t", want)
	}
}

// Call on a fresh profile for each additional seat. The first Continue Game
// row is the only room in this fixture.
func (b *browser) openRoom(origin, token string, seat int, dir string) {
	b.size(360, 640)
	b.call("Network.setCookie", params{"name": "__Host-paizin", "value": token, "url": origin + "/", "secure": true, "httpOnly": true, "path": "/"})
	b.call("Page.navigate", params{"url": origin})
	b.wait("Godot Web startup", func() bool {
		r := b.call("Runtime.evaluate", params{"expression": "!!document.querySelector('canvas') && !document.getElementById('status')"})
		return r["result"].(map[string]any)["value"] == true
	})
	b.wait("authenticated lobby", func() bool { return b.lobby })
	b.capture(filepath.Join(dir, "lobby.png"))
	b.click(180, 440)
	time.Sleep(600 * time.Millisecond)
	b.capture(filepath.Join(dir, "disclosure.png"))
	b.click(180, 408)
	time.Sleep(600 * time.Millisecond)
	b.checkDisclosure(true)
	b.capture(filepath.Join(dir, "continue.png"))
	b.click(180, 345)
	b.wait("room projection", func() bool { return b.view.Phase != "" })
	if b.view.Actor != seat || len(b.view.Players) != engine.PlayerCount || b.view.Phase != "setup" {
		b.t.Fatalf("expected a four-seat setup projection for seat %d", seat+1)
	}
}

// A fresh browser can create a profile, review a student, reload and
// confirm that draft without ever entering a credential or room code.
func TestSoloEntry(t *testing.T) {
	ts, _ := fixture(t)
	dir, err := os.MkdirTemp("", "paizin-solo-")
	check(t, err)
	t.Log("Review captures in", dir)
	b := launch(t, ts)
	b.size(360, 640)
	b.call("Page.navigate", params{"url": ts.URL})
	b.wait("startup", func() bool {
		r := b.call("Runtime.evaluate", params{"expression": "!!document.querySelector('canvas') && !document.getElementById('status')"})
		return r["result"].(map[string]any)["value"] == true
	})
	tap := func(x, y int, name string) {
		b.click(x, y)
		time.Sleep(650 * time.Millisecond)
		b.capture(filepath.Join(dir, name+".png"))
	}
	b.capture(filepath.Join(dir, "menu.png"))
	tap(180, 394, "friends-notice")
	tap(180, 470, "back")
	b.checkDisclosure(false)
	tap(180, 333, "solo-notice")
	tap(180, 408, "nickname")
	b.checkDisclosure(true)
	b.click(180, 325)
	time.Sleep(400 * time.Millisecond)
	for _, c := range "Mira" {
		b.call("Input.dispatchKeyEvent", params{"type": "keyDown", "key": string(c), "text": string(c)})
		b.call("Input.dispatchKeyEvent", params{"type": "keyUp", "key": string(c)})
	}
	time.Sleep(300 * time.Millisecond)
	b.click(180, 410)
	b.wait("solo setup", func() bool { return b.view.Phase == "setup" && len(b.view.Players) == 4 })
	tap(118, 135, "high-roller")
	tap(296, 340, "panglima")
	tap(142, 445, "maju")
	time.Sleep(1600 * time.Millisecond)
	b.view.Phase = ""
	b.call("Page.reload", params{})
	b.wait("restored session", func() bool { return b.lobby })
	b.checkDisclosure(true)
	tap(180, 440, "saved")
	b.click(180, 345)
	b.wait("resumed setup", func() bool { return b.view.Phase == "setup" })
	b.capture(filepath.Join(dir, "restored.png"))
	b.click(180, 516)
	b.wait("confirmed setup", func() bool { return b.view.Phase == "roll" })
	var player struct{ Ability, House, Class string }
	check(t, json.Unmarshal(b.view.Players[b.view.Actor], &player))
	if player.Ability != "high-roller" || player.House != "panglima" || player.Class != "maju" {
		t.Fatalf("unexpected selections after resuming setup: %+v", player)
	}
	b.capture(filepath.Join(dir, "board.png"))
	tap(60, 40, "player")
	tap(180, 505, "board-return")
	b.click(144, 535)
	b.wait("first roll", func() bool { return b.view.Phase != "roll" })
}
