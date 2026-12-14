FROM golang:1.25.5-alpine@sha256:ac09a5f469f307e5da71e766b0bd59c9c49ea460a528cc3e6686513d64a6f1fb AS build
WORKDIR /src
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -o /paizin ./cmd/paizin

FROM scratch
COPY --from=build /paizin /paizin
ENTRYPOINT ["/paizin"]
