package main

import (
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"time"

	"paizin.land/board/internal/engine"
	"paizin.land/board/internal/server"
	"paizin.land/board/internal/store"
)

func main() {
	path := os.Getenv("DB_PATH")
	if path == "" {
		path = "/data/paizin.sqlite"
	}
	open := store.Open
	if len(os.Args) == 1 {
		open = store.OpenServer
	}
	db, err := open(path)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	if len(os.Args) == 2 && os.Args[1] == "provision-player-choices" {
		if err := db.ProvisionPlayerChoices(store.DefaultPlayerChoices()); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-locations" {
		if err := db.ProvisionLocations(store.DefaultLocations()); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-heroine-cards" {
		if err := db.ProvisionActionCards(store.DefaultHeroineCards()); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-action-cards" {
		if err := db.ProvisionActionCards(store.DefaultActionCards()); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-global-cards" {
		if err := db.ProvisionActionCards(store.DefaultGlobalCards()); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-card-types" {
		if err := db.ProvisionActionCards(nil); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-location-kinds" {
		if err := db.ProvisionLocationKinds(); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) > 1 {
		if len(os.Args) != 3 {
			log.Fatal("usage: paizin [create|rotate|revoke NAME | provision-locations|provision-location-kinds|provision-card-types|provision-heroine-cards|provision-action-cards|provision-global-cards|provision-player-choices]")
		}
		token, err := db.Account(os.Args[1], os.Args[2])
		if err != nil {
			log.Fatal(err)
		}
		if token != "" {
			fmt.Println(token)
		}
		return
	}
	socket := os.Getenv("SOCKET_PATH")
	if socket == "" {
		socket = "/run/paizin/api.sock"
	}
	if info, err := os.Lstat(socket); err == nil && info.Mode()&os.ModeSocket == 0 {
		log.Fatal("socket path occupied by a non-socket file")
	}
	if err = os.Remove(socket); err != nil && !os.IsNotExist(err) {
		log.Fatal(err)
	}
	ln, err := net.Listen("unix", socket)
	if err != nil {
		log.Fatal(err)
	}
	defer ln.Close()
	srv := &http.Server{Handler: server.Handler(db, engine.Rules{StartingReputation: 50, RequireGlobalCalendar: true}), ReadHeaderTimeout: 5 * time.Second, IdleTimeout: time.Minute}
	log.Fatal(srv.Serve(ln))
}
