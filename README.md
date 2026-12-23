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
| iPhone app with simulated trains | Built |
| Nearest station from the phone's location | In progress |
| Trip planner | Planned |
| Server and database | Being designed |
| Tracking box on the train | Planned |

## Run it on your iPhone

1. Finish setting up xtool if you haven't: run `xtool setup` and point it at the Xcode 26 download from Apple.
2. Clone this repository into your WSL home folder: `git clone https://github.com/VectorCathedral/Transit.git`.
3. Connect the iPhone with a cable and unlock it. WSL can't see USB devices on its own, so pass the phone through with Microsoft's `usbipd` tool first.
4. In the project folder, run `xtool dev`.

It needs iOS 18 or later.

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

## Connecting a server later

The screens only know about `TrainFeed`, a protocol in `Data/TrainFeed.swift`. `SampleFeed` is the simulated version.

1. Write a `ServerFeed` that downloads trips and returns them as `Trip` values.
2. In `App/TransitApp.swift`, change `AppModel()` to `AppModel(feed: ServerFeed())`.

`Trip` follows the database diagram: a trip belongs to a train and a route, has a direction, and is either running or still on the timetable. The server needs to work out which two stations a train is between from its GPS position, so the Station table needs coordinates.

## Changing the map

`Data/MapLayout.swift` holds the drawing instructions and `Data/RailNetwork.swift` holds the order of stations. If you add a station, add it to both.
