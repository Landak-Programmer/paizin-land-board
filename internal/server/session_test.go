package server

import (
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestBrowserProfileAndRecovery(t *testing.T) {
	s := provisionedService(t)
	h := Handler(s.db, s.rules)
	var cookie *http.Cookie
	call := func(method, path, body string, status int) map[string]any {
		t.Helper()
		r := httptest.NewRequest(method, "https://school.test/api/"+path, strings.NewReader(body))
		if cookie != nil {
			r.AddCookie(cookie)
		}
		w := httptest.NewRecorder()
		h.ServeHTTP(w, r)
		if w.Code != status {
			t.Fatalf("%s returned %d, want %d", path, w.Code, status)
		}
		for _, c := range w.Result().Cookies() {
			if !c.Secure || !c.HttpOnly || c.Path != "/" || c.SameSite == 0 {
				t.Fatal("insecure session cookie")
			}
			cookie = c
		}
		var data map[string]any
		if status == 200 {
			if err := json.Unmarshal(w.Body.Bytes(), &data); err != nil {
				t.Fatal(err)
			}
		}
		return data
	}
	call("POST", "guest", `{"Name":" "}`, 400)
	user := call("POST", "guest", `{"Name":"Mira"}`, 200)
	if cookie == nil || call("GET", "session", "", 200)["id"] != user["id"] {
		t.Fatal("lost browser session")
	}
	room := call("POST", "rooms/solo", "{}", 200)["room"]
	call("PATCH", "profile", `{"Name":"Aini"}`, 200)
	code := call("POST", "recovery", "{}", 200)["code"].(string)
	claim := `{"Code":"` + code + `"}`
	call("POST", "recovery/claim", claim, 409)
	cookie = nil
	restored := call("POST", "recovery/claim", claim, 200)
	if restored["id"] != user["id"] || restored["name"] != "Aini" {
		t.Fatal("different player")
	}
	games := call("POST", "games", "{}", 200)["Games"].([]any)
	g := games[0].(map[string]any)
	names := g["Names"].([]any)
	if len(games) != 1 || g["Room"] != room || len(names) != 4 || names[0] != "Mira" || g["Phase"] != "setup" {
		t.Fatal("lost original solo game")
	}
	cookie = nil
	call("POST", "recovery/claim", claim, 400)
}
