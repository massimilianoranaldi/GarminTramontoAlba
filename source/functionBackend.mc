// ============================================================
// FunctionBackend.mc
// Ultima revisione: 2026-06-07
// Modifiche:
//   - Aggiunto salvataggio ultime coordinate valide in Application.Storage
//   - Fallback su lastLat/lastLon invece di Milano hardcodata
//   - Milano usata solo se non ci sono mai state coordinate valide
// ============================================================

import Toybox.Position;
import Toybox.System;
import Toybox.Lang;
import Toybox.Application;

class FunctionBackend {

    static const DEFAULT_LAT = "45.46";
    static const DEFAULT_LON = "9.19";

    function initialize() {
    }

    // Restituisce le coordinate come array [lat, lon]
    // Priorità: 1) GPS attivo  2) ultime coordinate salvate  3) default Milano
    function getCoords() as Array<String> {

        System.println(getTimestamp() + "FunctionBackend.getCoords: recupero coordinate");
        var info = Position.getInfo();

        if (info != null &&
            info.position != null &&
            info.accuracy != Position.QUALITY_NOT_AVAILABLE) {

            var coords = info.position.toDegrees() as Array<Double>;
            var lat = coords[0].format("%.2f");
            var lon = coords[1].format("%.2f");

            // esclude coordinate fake del simulatore (180.00)
            if (!lat.equals("180.00") && !lon.equals("180.00")) {
                // 2026-06-07: salva le ultime coordinate valide per uso futuro senza GPS
                Application.Storage.setValue("lastLat", lat);
                Application.Storage.setValue("lastLon", lon);
                System.println(getTimestamp() + "FunctionBackend.getCoords: GPS fix lat=" + lat + " lon=" + lon + " acc=" + info.accuracy);
                return [lat, lon];
            }
        }

        // 2026-06-07: prova le ultime coordinate salvate (es. Roma presa in precedenza)
        var lastLat = Application.Storage.getValue("lastLat") as String?;
        var lastLon = Application.Storage.getValue("lastLon") as String?;
        if (lastLat != null && lastLon != null) {
            System.println(getTimestamp() + "FunctionBackend.getCoords: uso ultime coordinate salvate lat=" + lastLat + " lon=" + lastLon);
            return [lastLat, lastLon];
        }

        // fallback Milano — solo se non ci sono mai state coordinate valide
        System.println(getTimestamp() + "FunctionBackend.getCoords: fallback default Milano lat=" + DEFAULT_LAT + " lon=" + DEFAULT_LON);
        return [DEFAULT_LAT, DEFAULT_LON];
    }
}
