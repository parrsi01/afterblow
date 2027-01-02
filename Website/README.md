# The website

Plain HTML, CSS and a little JavaScript. No tracking, no cookies, nothing from other servers:
even the lettering is the game's own, turned into a font. Every picture and film was painted
by the game, the trailer (`media/trailer.mp4`) included.

| To | Do |
|---|---|
| See it | `python3 -m http.server -d Website`, then open <http://localhost:8000> |
| Publish it | `sh Website/publish.sh`. It adds one site to a server with nginx, with a free `sslip.io` address and a certificate, and leaves the other sites alone |
| Use a real domain | Point it at the server, set `AFTERBLOW_ADDRESS` in `.private-deployment/publish.env`, publish again |
| Announce the next step | Change the two lines under the comment in `index.html`: test version, pre-order, App Store |
