import QtQuick
import QtQuick.Shapes
import qs.core
import qs.services
import "../../components/overview"
import "lib/skyline.js" as K

// Spider-Man's overview focus view (ModeDef.overviewView): a dusk city
// skyline, one building per workspace left to right, each workspace's live
// picture on a screen on its face, the spare empty one half-built at the
// end. Keeps the focus view's layout contract (components/overview/
// Strip.qml); FocusView does the keys, the list, the drag and the zoom.
// The geometry is lib/skyline.js.
Item {
    id: root

    property var control
    property var drag
    property var pictures
    property var cards
    property string wallpaper: ""
    property bool slide: false
    property bool showing: false
    // (The in properties are set just after the layout is made, so bindings
    // outside the cards read them null-safe.)

    // Workspaces step left and right.
    readonly property string axis: "horizontal"
    // The skyline slides under a still pointer.
    readonly property real layoutKey: row.x

    readonly property var ids: control?.ids ?? []
    readonly property var geo: K.layout(ids, ids.length > 0 ? ids[ids.length - 1] : 0, Math.max(1, width), Math.max(1, height), Math.max(0, control?.index ?? 0))

    // A point in window coordinates as the layout sees it: the row may be
    // mid-slide, so this is what's drawn under the pointer.
    function unslid(pos: point): point {
        return Qt.point(pos.x - row.x + geo.offset, pos.y);
    }

    function itemOf(id: int): var {
        return geo.items.find(it => it.id === id) ?? null;
    }

    function buildingItem(id: int): Item {
        buildings.count;
        for (let i = 0; i < buildings.count; i++) {
            const b = buildings.itemAt(i);
            if (b && b.workspace === id)
                return b;
        }
        return null;
    }

    function cardItem(id: int): Item {
        return buildingItem(id)?.card ?? null;
    }

    function tileItem(address: string): Item {
        for (let i = 0; i < buildings.count; i++) {
            const t = buildings.itemAt(i)?.card.tileFor(address) ?? null;
            if (t)
                return t;
        }
        return null;
    }

    function cardAt(pos: point): int {
        const p = unslid(pos);
        return K.hit(geo, p.x, p.y);
    }

    function gapAt(pos: point): int {
        const p = unslid(pos);
        return K.gapAt(geo, p.x, p.y);
    }

    // The building a click is landing on (0: none), so Spidey swings there
    // as the view closes. Enter lands where he already stands; Esc stays.
    property int clickedTo: 0

    function pick(id: int) {
        clickedTo = id;
    }

    onShowingChanged: {
        if (showing)
            clickedTo = 0;
    }

    // The skyline animates the switch itself: no second swing across the
    // desktop after it (Swing follows other switches). Claimed as the
    // command goes out, so Hyprland following a moved window on close
    // doesn't use the claim up first.
    Connections {
        target: root.control ?? null

        function onDispatching() {
            if (root.control.landingId !== root.control.activeId)
                WorkspaceLead.claim(root.control.monitorName);
        }
    }

    // Where he stands in front of a building: on the street, toward its
    // right, in the row's coordinates.
    function standOf(id: int): var {
        const it = itemOf(id);
        return it ? Qt.point(it.x - geo.offset + it.w * 0.78, geo.ground) : null;
    }

    // The selected workspace's apps, for the ticker.
    readonly property string ticker: {
        const id = control?.selectedId ?? 0, mon = control?.monitorName ?? "";
        const names = [];
        for (const w of Windows.list)
            if (w.workspace === id && w.monitor === mon && w.appClass !== "") {
                const n = w.appClass.replace(/^.*\./, "").toUpperCase();
                if (names.indexOf(n) < 0)
                    names.push(n);
            }
        return names.join(" · ");
    }

    SkylineSky {
        anchors.fill: parent
        ground: root.geo.ground
    }

    // Everything that slides: x is the layout's offset, so a building at
    // it.x in the layout sits at it.x - offset here.
    Item {
        id: row
        x: root.geo.offset
        width: root.width
        height: root.height

        Behavior on x {
            enabled: root.slide && !Settings.reduceMotion
            NumberAnimation {
                duration: 300 / Math.max(0.5, Math.min(2, Settings.motionSpeed))
                easing.type: Easing.OutCubic
            }
        }

        Repeater {
            id: buildings
            model: root.cards

            SkylineBuilding {
                id: building
                required property int wid
                readonly property var it: root.itemOf(wid)
                readonly property alias card: card
                visible: it !== null
                x: (it?.x ?? 0) - root.geo.offset
                y: it?.y ?? 0
                width: it?.w ?? 0
                height: it?.h ?? 0
                workspace: wid
                screen: Qt.rect((it?.sx ?? 0) - (it?.x ?? 0), (it?.sy ?? 0) - (it?.y ?? 0), root.geo.sw, root.geo.sh)
                half: it?.half ?? false
                selected: wid === root.control.selectedId
                ticker: root.ticker

                // A click anywhere on the building goes there.
                MouseArea {
                    anchors.fill: parent
                    z: -1
                    onClicked: {
                        root.pick(building.wid);
                        root.control.go(building.wid);
                    }
                }

                WorkspaceCard {
                    id: card
                    parent: building.slot
                    anchors.fill: parent
                    workspace: building.wid
                    monitor: root.control.monitorName
                    monitorWidth: root.width
                    monitorHeight: root.height
                    selected: building.selected
                    dropTarget: building.wid === root.drag.dropId
                    live: building.wid === root.control.activeId
                    // Hidden windows keep drawing while a view is open
                    // (LiveHidden); their pictures are taken this often.
                    poll: 100
                    // The half-built one's screen is blank.
                    wallpaper: building.half ? "" : root.wallpaper
                    hiddenAddress: root.drag.pendingAddress
                    pickedAddress: building.selected ? root.control.pickedAddress : ""
                    stills: root.pictures.urls
                    onClicked: {
                        root.pick(building.wid);
                        root.control.go(building.wid);
                    }
                    onTileClicked: address => {
                        root.pick(building.wid);
                        root.control.openWindow(address, building.wid);
                    }
                    onTileDragStarted: (tile, pos) => {
                        // Taken before the drag hides the tile.
                        root.pictures.grab(tile, tile.window.address, null);
                        root.drag.start(building.wid, tile, pos);
                    }
                    onTileDragMoved: pos => root.drag.move(pos)
                    onTileDragEnded: (address, pos) => root.drag.end(address, pos)
                }
            }
        }

        // Webs: a sagging strand from each roof's right corner to the next
        // roof's left corner.
        Repeater {
            model: Math.max(0, root.geo.items.length - 1)

            Shape {
                id: web
                required property int index
                readonly property var a: root.geo.items[index]
                readonly property var b: root.geo.items[index + 1]
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    fillColor: "transparent"
                    strokeColor: Theme.ink
                    strokeWidth: 2
                    startX: web.a.x + web.a.w - root.geo.offset
                    startY: web.a.y

                    PathQuad {
                        x: web.b.x - root.geo.offset
                        y: web.b.y
                        controlX: (web.a.x + web.a.w + web.b.x) / 2 - root.geo.offset
                        controlY: Math.max(web.a.y, web.b.y) + root.height * 0.12
                    }
                }
            }
        }

        // Where a dragged window would make a new workspace: a bar standing
        // in the gap it's over.
        Rectangle {
            readonly property int k: (root.drag?.insertId ?? 0) > 0 ? root.gapAt(root.drag.pointer) : 0
            readonly property var a: k > 0 ? root.itemOf(k - 1) : null
            readonly property var b: a ? root.geo.items[root.geo.items.indexOf(a) + 1] ?? null : null
            visible: b !== null
            width: Math.max(4, root.geo.sw * 0.03)
            x: a && b ? (a.x + a.w + b.x) / 2 - width / 2 - root.geo.offset : 0
            y: a && b ? Math.min(a.y, b.y) : 0
            height: a && b ? root.geo.ground - y : 0
            color: Theme.accent
        }

        // Spidey: on the street in front of the selected building while
        // open, swinging along it on webs to the roofs; a click elsewhere
        // swings him to the building it lands on as the view closes.
        SkylinePerch {
            anchors.fill: parent
            animate: root.slide && !Settings.reduceMotion
            anchorAt: (x0, x1) => {
                const a = K.anchorFor(root.geo, x0 + root.geo.offset, x1 + root.geo.offset);
                return { x: a.x - root.geo.offset, y: a.y };
            }
            target: {
                const c = root.control;
                if (!c)
                    return null;
                return root.standOf(!root.showing && root.clickedTo > 0 ? root.clickedTo : c.selectedId);
            }
        }
    }
}
