package main

import (
	"encoding/json"
	"fmt"
	"log"
	"net"
	"net/http"
	"os"
	"time"

	"paizin.land/board/internal/content"
	"paizin.land/board/internal/server"
	"paizin.land/board/internal/store"
)

func main() {
	path := os.Getenv("DB_PATH")
	if path == "" {
		path = "/data/paizin.sqlite"
	}
	db, err := store.Open(path)
	if err != nil {
		log.Fatal(err)
	}
	defer db.Close()
	if len(os.Args) == 2 && os.Args[1] == "provision-locations" {
		var locations []store.Location
		for i, space := range content.Campus().Board {
			locations = append(locations, store.Location{ID: space.ID, Position: i, Name: space.Name, Kind: "neutral", Price: 5})
		}
		if err := db.ProvisionLocations(locations); err != nil {
			log.Fatal(err)
		}
		return
	}
	if len(os.Args) == 2 && os.Args[1] == "provision-action-cards" {
		var cards []store.Card
		for id, card := range content.Campus().Cards {
			kind := card.Category
			if kind == "personal" {
				kind = "action"
			}
			card.Category = kind
			data, err := json.Marshal(card)
			if err != nil {
				log.Fatal(err)
			}
			cards = append(cards, store.Card{ID: id, Type: kind, Definition: string(data)})
		}
		if err := db.ProvisionActionCards(cards); err != nil {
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
			log.Fatal("usage: paizin [create|rotate|revoke NAME | provision-location-kinds|provision-action-cards|provision-locations]")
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
	srv := &http.Server{Handler: server.Handler(db, content.Campus()), ReadHeaderTimeout: 5 * time.Second, IdleTimeout: time.Minute}
	log.Fatal(srv.Serve(ln))
}
