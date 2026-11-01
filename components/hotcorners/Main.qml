import QtQuick
import Quickshell
import qs.services
import "../../services/lib/hotcorners.js" as H

// Hot corners: moving the pointer into a screen corner runs the action set
// for it (Settings > Overview). Every screen gets all four corners.
Scope {
    Variants {
        model: H.CORNERS

        Scope {
            id: perCorner
            required property string modelData

            Variants {
                model: Quickshell.screens

                Corner {
                    required property var modelData
                    screen: modelData
                    corner: perCorner.modelData
                }
            }
        }
    }
}
