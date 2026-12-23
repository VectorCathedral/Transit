# Transit

Transit is a train tracking app for iPhone, built with SwiftUI for Cape Town's commuter rail network. It shows where each train is on a rail diagram, when it should reach your stop, and every stop along its trip.

> **The trains are simulated.** The app isn't connected to real trains yet, so please don't plan a journey with it.

## What it does

- **Map:** a rail diagram you can zoom and drag, with trains moving along it. Tap a train to follow it, or show one line at a time.
- **Your stop:** pick your station to see the next train and everything else on the way.
- **Lines:** browse all five lines and see how many trains are running on each.
- **Trip:** follow one train stop by stop, with arrival times and whether it's running late.

## Project status

| Part | Status |
|---|---|
| iPhone app with simulated trains | Built, and running on an iPhone |
| Nearest station from the phone's location | In progress |
| Trip planner | Planned |
| Database | Designed, tables not created yet |
| Server | Not started |
| Tracking box on the train | Planned |

## Run it on your iPhone

You need a Windows PC with WSL (Ubuntu), an iPhone on iOS 18 or later, and an Apple ID. A free one works.

### Get the code

The first time, clone it into your WSL home folder:

```
git clone https://github.com/VectorCathedral/Transit.git ~/transit-app
```

After that, get the latest version with:

```
cd ~/transit-app && git pull
```

### Build it in Ubuntu

If you haven't set up xtool yet, run `xtool setup` and point it at the Xcode download from Apple. Then, in the project folder:

```
xtool dev build
rm -rf Payload Transit.ipa
mkdir Payload && cp -r xtool/Transit.app Payload/
zip -qr Transit.ipa Payload
cp Transit.ipa /mnt/c/Users/YOUR_WINDOWS_NAME/Downloads/
```

Your Windows folder name can differ from your Ubuntu username. Run `ls /mnt/c/Users` to check.

### Install it from Windows

`xtool dev` is meant to build and install in one go. On our PC it kept stopping at "Connecting", because the USB link through WSL stalled on larger transfers. Installing from Windows with Sideloadly worked.

1. Install iTunes from Apple's website, not the Microsoft Store, for the iPhone driver. Restart the PC.
2. Install Sideloadly from [sideloadly.io](https://sideloadly.io). It's a third-party app that asks for your Apple ID, so consider using a spare one.
3. Plug in the iPhone, unlock it and tap **Trust**.
4. In Sideloadly, choose the iPhone, drag in `Transit.ipa`, enter your Apple ID and press **Start**.
5. On the iPhone, trust your Apple ID in Settings > General > VPN & Device Management.
6. If the phone asks for Developer Mode, turn it on in Settings > Privacy & Security. The option only appears once an app like this has been installed.

With a free Apple ID the app stops opening after 7 days. Install it again to renew it.

### If something goes wrong

| Problem | What to try |
|---|---|
| Sideloadly says "no devices detected" | Restart the PC after installing iTunes. If the phone was passed to WSL, run `usbipd detach --busid <BUSID>` in PowerShell |
| `usbipd` not found | It's a Windows tool. Run it in PowerShell as administrator, not in Ubuntu |
| xtool shows a 503 "server busy" error | The outside server xtool uses for Apple sign-in is overloaded. Wait and try again |
| `ideviceinfo` or xtool gives a mux or lockdown error | Restart `usbmuxd` in Ubuntu, then detach and attach the phone again with `usbipd` |

## Where things are

| Folder in `Sources/Transit` | What it holds |
|---|---|
| `App` | The app's start, the three tabs, and `AppModel`, which holds the rider's choices and the latest trips |
| `Model` | What a line, route, trip and arrival are, plus the wording and the map camera |
| `Data` | The rail network, the map drawing, and where the trains come from |
| `Design` | Every colour, in light and dark |
| `Components` | Pieces used on more than one screen |
| `Screens` | Map, Lines, Trip, and the pop-up sheets |

Good files to read first: `Model/Trip.swift`, then `App/AppModel.swift`, then `Screens/Trip/TripScreen.swift`.

## How it works

1. `TransitApp` starts the app, creates one shared `AppModel` and opens `RootView`.
2. `RootView` holds the three tabs and the pop-up sheets, and starts the updates.
3. `AppModel` asks its feed for trips over and over, and keeps the rider's choices. If a request fails, the last known trains stay on screen and are marked as possibly out of date.
4. The screens read everything from `AppModel`.

The **focus train** is the one in the bottom card and on the Trip tab. It's the train you tapped or, if you haven't picked one, the next train to your stop. Your stop is saved between launches and starts as Claremont.

`SampleFeed` runs eleven simulated trains at ten times real speed. Some run late, and train 11 has stopped reporting, so you can see how the app shows old data.

## What's next

### Nearest station

The app will set your stop to the station closest to you.

1. Ask for permission to use the location while the app is open.
2. Get the phone's position once, with no constant tracking.
3. Measure the straight-line distance to every station and pick the closest.
4. Make it your stop automatically. If every station is more than 20 km away, keep the saved one.

This needs coordinates for all 125 stations. So far 118 are found, Worcester's is approximate, and six on the Worcester line are missing: Voëlvlei, Tulbaghweg, Artois, Botha, Goudini Road and Chavonnes. Most come from OpenStreetMap, so the app must credit "© OpenStreetMap contributors".

### Trip planner

The Trip tab will get a "where to" section. The starting station comes from your location or is typed in, and you choose the station where you want to get off.

### Live trains

- An ESP32-S3 board with GPS stays on one train and sends its position to a server. Each box is tied to its train by a box ID and a train ID.
- The server stores the positions and the timetable. It starts a trip at its scheduled time and ends it, so the box never has to know which trip it's on.
- The line and direction belong to the trip and are stored separately from the position reports.

## Database design

Nine tables:

| Table | One row is |
|---|---|
| Line | one service line, such as Cape Town to Simon's Town |
| Station | one station, with its coordinates and a radius |
| Line stop | one station's place in the order on one line |
| Train | one train, and the line it runs on |
| Box | one tracking box, fixed to one train |
| Schedule | one timetabled run: train, direction, departure time and days |
| Schedule stop | the time a run is due at one station |
| Trip | one actual journey, opened and closed by the server |
| Position report | one message from a box |

Rules the server follows:

- It opens a trip at the scheduled time and closes it when the train is inside the end station's radius.
- It also closes a trip if the box goes quiet for about ten minutes, so the app never shows a ghost train.
- Each position report keeps two times: when the GPS took the reading and when the server received it.
- The same box can't have two reports with the same recorded time, so a resent message isn't stored twice.

Still to decide: whether a train always stays on one line. If it can switch during the day, the line moves from Train to Schedule.

## Connecting a server later

The app never connects to the database itself, because a password inside an app can be extracted. The box and the app both talk to the server, and only the server talks to the database.


The screens only know about `TrainFeed`, a protocol in `Data/TrainFeed.swift`. `SampleFeed` is the simulated version.

1. Write a `ServerFeed` that downloads trips and returns them as `Trip` values.
2. In `App/TransitApp.swift`, change `AppModel()` to `AppModel(feed: ServerFeed())`.

`Trip` follows the database diagram: a trip belongs to a train and a route, has a direction, and is either running or still on the timetable. The server needs to work out which two stations a train is between from its GPS position, so the Station table needs coordinates.

Route IDs and station names from the server must match `Data/RailNetwork.swift` exactly, such as `simons-town` and `Simon's Town`.

## Changing the map

`Data/MapLayout.swift` holds the drawing instructions and `Data/RailNetwork.swift` holds the order of stations. If you add a station, add it to both.

The order of stations follows the rail operations map, with two things to know:

- The project's `routes.json` leaves out Pinelands to Langa, and joins Kentemade to Mutual where the map joins it to Ysterplaat. Fix both before loading it into the database.
- The Bellville via Sarepta service is assumed to leave the city via Pinelands. This hasn't been confirmed.
