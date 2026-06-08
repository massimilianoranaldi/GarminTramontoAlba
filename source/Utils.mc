// Utils.mc
import Toybox.System;
import Toybox.Lang;

(:background)
function getTimestamp() as String {
    var now = System.getClockTime();
    var ms  = System.getTimer() % 1000;
    return "[" + now.hour.format("%02d") + ":" +
           now.min.format("%02d")  + ":" +
           now.sec.format("%02d")  + "." +
           ms.format("%03d") + "]";
}

