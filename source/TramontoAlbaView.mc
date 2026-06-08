// ============================================================
// TramontoAlbaView.mc
// Ultima revisione: 2026-06-07
// Modifiche:
//   - Fix null check su _alba.getWidth() e _tramonto.getWidth() (crash su dispositivo)
//   - Fix getWidth() → getHeight() per posizionamento verticale icone calorie e scale
//   - Fix toString() su Number? nullable (temperature, apparent_temperature, wind_speed, cloud_cover)
//   - Firma loadWeatherIcon aggiornata a Number? per gestire wcode null
//   - Rimosse variabili inutilizzate: _meteoData, _weatherCode
//   - Pulizia commenti e formattazione
// ============================================================

import Toybox.Application;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;
import Toybox.Background;
import Toybox.Time;
import Toybox.Attention;
import Toybox.ActivityMonitor;

class TramontoAlbaView extends WatchUi.WatchFace {

    var _functionBackend as FunctionBackend;

    // ── icone statiche ───────────────────────────────────────
    var _btOn          as BitmapResource or Null = null;
    var _btOff         as BitmapResource or Null = null;
    var _stepIcon      as BitmapResource or Null = null;
    var _medagliaIcon  as BitmapResource or Null = null;
    var _scaleIcon     as BitmapResource or Null = null;
    var _calorieIcon   as BitmapResource or Null = null;
    var _alba          as BitmapResource or Null = null;
    var _tramonto      as BitmapResource or Null = null;
    var _windIcon      as BitmapResource or Null = null;
    var _termIcon      as BitmapResource or Null = null;
    var _copIcon       as BitmapResource or Null = null;

    // ── coordinate di disegno ────────────────────────────────
    var _YOra     as Integer = 55;
    var _XYcenter as Integer = 130;

    // ── variabili alba/tramonto ──────────────────────────────
    var _sunrise as String or Null = null;
    var _sunset  as String or Null = null;
    var _city    as String or Null = null;

    // ── meteo ora corrente ───────────────────────────────────
    var _weatherIcon  as BitmapResource or Null = null;
    var _weatherDescr as String or Null = null;
    var _weatherTime  as String or Null = null;
    var _windValue    as String or Null = null;
    var _termValue    as String or Null = null;
    var _termPercepita as String or Null = null;
    var _copValue     as String or Null = null;

    // ── meteo +1h ────────────────────────────────────────────
    var _weather1Icon  as BitmapResource or Null = null;
    var _weather1Descr as String or Null = null;
    var _term1Value    as String or Null = null;
    var _term1Percepita as String or Null = null;

    // ── meteo +2h ────────────────────────────────────────────
    var _weather2Icon  as BitmapResource or Null = null;
    var _weather2Descr as String or Null = null;
    var _term2Value    as String or Null = null;
    var _term2Percepita as String or Null = null;

    // ────────────────────────────────────────────────────────
    function initialize() {
        WatchFace.initialize();
        _functionBackend = new FunctionBackend();
    }

    // ── onLayout ─────────────────────────────────────────────
    function onLayout(dc as Dc) as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onLayout");
        setLayout(Rez.Layouts.WatchFace(dc));
    }

    // ── onShow: carica le risorse in memoria ─────────────────
    function onShow() as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onShow: inizio");

        if (_btOn == null)         { _btOn         = Application.loadResource(Rez.Drawables.btOn)        as BitmapResource; }
        if (_btOff == null)        { _btOff        = Application.loadResource(Rez.Drawables.btOff)       as BitmapResource; }
        if (_alba == null)         { _alba         = Application.loadResource(Rez.Drawables.alba)        as BitmapResource; }
        if (_tramonto == null)     { _tramonto     = Application.loadResource(Rez.Drawables.tramonto)    as BitmapResource; }
        if (_windIcon == null)     { _windIcon     = Application.loadResource(Rez.Drawables.windIcon)    as BitmapResource; }
        if (_weatherIcon == null)  { _weatherIcon  = Application.loadResource(Rez.Drawables.wi_na)       as BitmapResource; }
        if (_weather1Icon == null) { _weather1Icon = Application.loadResource(Rez.Drawables.wi_na)       as BitmapResource; }
        if (_weather2Icon == null) { _weather2Icon = Application.loadResource(Rez.Drawables.wi_na)       as BitmapResource; }
        if (_termIcon == null)     { _termIcon     = Application.loadResource(Rez.Drawables.term)        as BitmapResource; }
        if (_copIcon == null)      { _copIcon      = Application.loadResource(Rez.Drawables.copertura)   as BitmapResource; }
        if (_stepIcon == null)     { _stepIcon     = Application.loadResource(Rez.Drawables.step)        as BitmapResource; }
        if (_medagliaIcon == null) { _medagliaIcon = Application.loadResource(Rez.Drawables.medaglia)    as BitmapResource; }
        if (_scaleIcon == null)    { _scaleIcon    = Application.loadResource(Rez.Drawables.scale)       as BitmapResource; }
        if (_calorieIcon == null)  { _calorieIcon  = Application.loadResource(Rez.Drawables.fire)        as BitmapResource; }

        System.println(getTimestamp() + "TramontoAlbaView.onShow: risorse caricate");

        var coords = _functionBackend.getCoords();
        System.println(getTimestamp() + "TramontoAlbaView.onShow: lat=" + (coords[0] as String) + " lon=" + (coords[1] as String));

        // 2026-06-07: ripristino dati meteo dalla cache ad ogni onShow
        // risolve il problema dei dati che spariscono quando si preme BACK o altri tasti
        var data = Application.Storage.getValue("meteo") as Dictionary?;
        if (data != null) {
            System.println(getTimestamp() + "TramontoAlbaView.onShow: dati meteo in cache, ripristino");
            onMeteoReceived(data);
        } else {
            System.println(getTimestamp() + "TramontoAlbaView.onShow: nessun dato in cache");
        }
    }

    // ── onUpdate: disegna tutto ───────────────────────────────
    function onUpdate(dc as Dc) as Void {
        View.onUpdate(dc);

        // ── METEO ORA CORRENTE ────────────────────────────────
        if (_weatherIcon != null) {
            dc.drawBitmap(35 - (_weatherIcon.getWidth() / 2), 112 - (_weatherIcon.getHeight() / 2), _weatherIcon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(95, 110, Graphics.FONT_XTINY,
            _weatherDescr != null ? _weatherDescr : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_windIcon != null) {
            dc.drawBitmap(35 - (_windIcon.getWidth() / 2), 130 - (_windIcon.getHeight() / 2), _windIcon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(95, 130, Graphics.FONT_XTINY,
            _windValue != null ? _windValue  : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_termIcon != null) {
            dc.drawBitmap(110 - (_termIcon.getWidth() / 2), 120 - (_termIcon.getHeight() / 2), _termIcon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(155, 110, Graphics.FONT_XTINY,
            _termValue != null ? _termValue : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(155, 130, Graphics.FONT_XTINY,
            _termPercepita != null ? _termPercepita : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        if (_copIcon != null) {
            dc.drawBitmap(180 - (_copIcon.getWidth() / 2), 130 - (_copIcon.getHeight() / 2), _copIcon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(195, 110, Graphics.FONT_XTINY,
            _city != null ? _city : "n.d.",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(0xB3B3B3, Graphics.COLOR_TRANSPARENT);
        dc.drawText(225, 130, Graphics.FONT_XTINY,
            _copValue != null ? _copValue : "n.d.",
            Graphics.TEXT_JUSTIFY_VCENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── METEO +1H ─────────────────────────────────────────
        if (_weather1Icon != null) {
            dc.drawBitmap(60 - (_weather1Icon.getWidth() / 2), 170 - (_weather1Icon.getHeight() / 2), _weather1Icon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(60 + 16, 185, Graphics.FONT_XTINY,
            _weather1Descr != null ? _weather1Descr : "n.d.",
            Graphics.TEXT_JUSTIFY_VCENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(125, 170, Graphics.FONT_XTINY,
            _term1Value != null ? _term1Value : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(125, 185, Graphics.FONT_XTINY,
            _term1Percepita != null ? _term1Percepita : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── METEO +2H ─────────────────────────────────────────
        if (_weather2Icon != null) {
            dc.drawBitmap(155 - (_weather2Icon.getWidth() / 2), 170 - (_weather2Icon.getHeight() / 2), _weather2Icon);
        }
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(155 + 16, 185, Graphics.FONT_XTINY,
            _weather2Descr != null ? _weather2Descr : "n.d.",
            Graphics.TEXT_JUSTIFY_VCENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(215, 170, Graphics.FONT_XTINY,
            _term2Value != null ? _term2Value : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        dc.setColor(Graphics.COLOR_RED, Graphics.COLOR_TRANSPARENT);
        dc.drawText(215, 185, Graphics.FONT_XTINY,
            _term2Percepita != null ? _term2Percepita : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── BATTERIA ──────────────────────────────────────────
        var stats = System.getSystemStats();
        var batteryLevel = stats.battery;
        var batWidth  = 30;
        var batHeight = 12;
        var batX = 130 - (batWidth / 2) - 15;
        var batY = 220;

        var batColor;
        if (batteryLevel > 50)      { batColor = Graphics.COLOR_GREEN;  }
        else if (batteryLevel > 20) { batColor = Graphics.COLOR_YELLOW; }
        else                        { batColor = Graphics.COLOR_RED;    }

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(1);
        dc.drawRoundedRectangle(batX, batY, batWidth, batHeight, 2);
        dc.fillRoundedRectangle(batX + batWidth, batY + 3, 3, 6, 1);

        var fillWidth = ((batWidth - 4) * batteryLevel / 100).toNumber();
        dc.setColor(batColor, batColor);
        dc.fillRoundedRectangle(batX + 2, batY + 2, fillWidth, batHeight - 4, 1);

        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(batX + batWidth + 8, batY + (batHeight / 2), Graphics.FONT_XTINY,
            batteryLevel.format("%d") + "%",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── DATA ──────────────────────────────────────────────
        var now  = Time.now();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);

        var italianDays   = ["DOM", "LUN", "MAR", "MER", "GIO", "VEN", "SAB"] as Array<String>;
        var italianMonths = ["GEN", "FEB", "MAR", "APR", "MAG", "GIU", "LUG", "AGO", "SET", "OTT", "NOV", "DIC"] as Array<String>;

        var dowIndex = (info.day_of_week as Number) - 1;
        if (dowIndex < 0 || dowIndex > 6) { dowIndex = 0; }
        var monIndex = (info.month as Number) - 1;
        if (monIndex < 0 || monIndex > 11) { monIndex = 0; }

        var dayOfWeek  = italianDays[dowIndex];
        var dayOfMonth = info.day.format("%02d");
        var month      = italianMonths[monIndex];

        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(70, _YOra, Graphics.FONT_XTINY, dayOfWeek,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(185, _YOra - 7, Graphics.FONT_XTINY, dayOfMonth,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(185, _YOra + 7, Graphics.FONT_XTINY, month,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── ORA ───────────────────────────────────────────────
        var timeFormat = "$1$:$2$";
        var clockTime  = System.getClockTime();
        var hours      = clockTime.hour;

        if (!System.getDeviceSettings().is24Hour) {
            if (hours > 12) { hours = hours - 12; }
        } else {
            if (Application.Properties.getValue("UseMilitaryFormat")) {
                timeFormat = "$1$$2$";
                hours = hours.format("%02d");
            }
        }

        var timeString = Lang.format(timeFormat, [hours.format("%02d"), clockTime.min.format("%02d")]);
        var fgColor = Application.Properties.getValue("ForegroundColor") as Number;
        dc.setColor(fgColor, Graphics.COLOR_TRANSPARENT);
        dc.drawText(_XYcenter, _YOra, Graphics.FONT_LARGE, timeString,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── BLUETOOTH ────────────────────────────────────────
        var phoneConnected = System.getDeviceSettings().phoneConnected;
        if (phoneConnected) {
            if (_btOn != null)  { dc.drawBitmap(130 - (_btOn.getWidth()  / 2), 73, _btOn);  }
        } else {
            if (_btOff != null) { dc.drawBitmap(130 - (_btOff.getWidth() / 2), 73, _btOff); }
        }

        // ── ALBA ─────────────────────────────────────────────
        // 2026-06-07: aggiunto null check su _alba prima di .getWidth() per evitare crash su dispositivo
        if (_alba != null) {
            dc.drawBitmap(35, 70, _alba);
            dc.setColor(0xFFCC00, Graphics.COLOR_TRANSPARENT);
            dc.drawText(35 + _alba.getWidth(), 70, Graphics.FONT_XTINY,
                _sunrise != null ? _sunrise : "hh:mi?",
                Graphics.TEXT_JUSTIFY_LEFT);
        }

        // ── TRAMONTO ─────────────────────────────────────────
        // 2026-06-07: aggiunto null check su _tramonto prima di .getWidth() per evitare crash su dispositivo
        if (_tramonto != null) {
            dc.drawBitmap(225 - _tramonto.getWidth(), 70, _tramonto);
            dc.setColor(0x0000FF, Graphics.COLOR_TRANSPARENT);
            dc.drawText(225 - _tramonto.getWidth(), 70, Graphics.FONT_XTINY,
                _sunset != null ? _sunset : "hh:mi?",
                Graphics.TEXT_JUSTIFY_RIGHT);
        }

        // ── LABEL +1H / +2H ──────────────────────────────────
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        dc.drawText(80,  150, Graphics.FONT_XTINY, "+1H",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        dc.drawText(180, 150, Graphics.FONT_XTINY, "+2H",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── STEP / ARCO ───────────────────────────────────────
        var steps = ActivityMonitor.getInfo().steps;
        var goal  = ActivityMonitor.getInfo().stepGoal;

        if (steps != null && goal != null && steps >= goal) {
            if (_medagliaIcon != null) {
                dc.drawBitmap(110 - (_medagliaIcon.getWidth() / 2), 20, _medagliaIcon);
            }
        } else {
            if (_stepIcon != null) {
                dc.drawBitmap(110 - (_stepIcon.getWidth() / 2), 20, _stepIcon);
            }
        }

        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(150, 30, Graphics.FONT_XTINY,
            steps != null ? steps : "n.d.",
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);

        var degrees = (steps != null && goal != null && goal > 0)
            ? (360.0 * steps / goal).toNumber()
            : 0;
        if (degrees > 360) { degrees = 360; }

        if (degrees > 0) {
            dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
            dc.setPenWidth(14);
            dc.drawArc(_XYcenter, _XYcenter, 123, Graphics.ARC_CLOCKWISE, 90, 90 - degrees);

            // cap stondati
            var startX = (_XYcenter + 122 * Math.cos(Math.toRadians(90))).toNumber();
            var startY = (_XYcenter - 122 * Math.sin(Math.toRadians(90))).toNumber();
            dc.fillCircle(startX, startY, 5);

            var endAngle = 90 - degrees;
            var endX = (_XYcenter + 122 * Math.cos(Math.toRadians(endAngle))).toNumber();
            var endY = (_XYcenter - 122 * Math.sin(Math.toRadians(endAngle))).toNumber();
            dc.fillCircle(endX, endY, 5);
        }

        // ── CALORIE ───────────────────────────────────────────
        var calorie = ActivityMonitor.getInfo().calories;
        // 2026-06-07: fix getWidth() → getHeight() per posizionamento verticale corretto
        if (_calorieIcon != null) {
            dc.drawBitmap(70  - (_calorieIcon.getWidth() / 2), 205 - (_calorieIcon.getHeight() / 2), _calorieIcon);
        }
        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(120, 205, Graphics.FONT_XTINY,
            calorie != null ? calorie : "n.d.",
            Graphics.TEXT_JUSTIFY_RIGHT | Graphics.TEXT_JUSTIFY_VCENTER);

        // ── PIANI / SCALE ─────────────────────────────────────
        var scale = ActivityMonitor.getInfo().floorsClimbed;
        // 2026-06-07: fix getWidth() → getHeight() per posizionamento verticale corretto
        if (_scaleIcon != null) {
            dc.drawBitmap(190 - (_scaleIcon.getWidth() / 2), 205 - (_scaleIcon.getHeight() / 2), _scaleIcon);
        }
        dc.setColor(0x00FFFF, Graphics.COLOR_TRANSPARENT);
        dc.drawText(140, 205, Graphics.FONT_XTINY,
            scale != null ? scale : "n.d.",
            Graphics.TEXT_JUSTIFY_LEFT | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // ── onHide: libera la memoria ─────────────────────────────
    function onHide() as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onHide");
        _background = null;
    }

    // ── onExitSleep ───────────────────────────────────────────
    function onExitSleep() as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onExitSleep");

        var coords = _functionBackend.getCoords();
        Application.Storage.setValue("lat", coords[0] as String);
        Application.Storage.setValue("lon", coords[1] as String);

        var registeredTime = Background.getTemporalEventRegisteredTime() as Time.Moment?;
        if (registeredTime != null) {
            System.println(getTimestamp() + "TramontoAlbaView.onExitSleep: timer già attivo");
        } else {
            System.println(getTimestamp() + "TramontoAlbaView.onExitSleep: registro timer 15 min");
            Background.registerForTemporalEvent(new Time.Duration(15 * 60));
        }

        var data = Application.Storage.getValue("meteo") as Dictionary?;
        if (data != null) {
            System.println(getTimestamp() + "TramontoAlbaView.onExitSleep: dati meteo in cache");
            onMeteoReceived(data);
        }
    }

    // ── onEnterSleep ──────────────────────────────────────────
    function onEnterSleep() as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onEnterSleep");
    }

    // ── onMeteoReceived ───────────────────────────────────────
    function onMeteoReceived(data as Dictionary?) as Void {
        System.println(getTimestamp() + "TramontoAlbaView.onMeteoReceived");

        if (data == null) {
            System.println(getTimestamp() + "TramontoAlbaView.onMeteoReceived: nessun dato");
            return;
        }

        // dati globali
        var raw = data.get("city") as String?;
        _city    = (raw != null && raw.length() > 10) ? raw.substring(0, 8) + "." : raw;
        _sunrise = extractTime(data.get("sunrise") as String?);
        _sunset  = extractTime(data.get("sunset")  as String?);

        var forecast = data.get("forecast") as Array?;
        if (forecast == null || forecast.size() == 0) {
            WatchUi.requestUpdate();
            return;
        }

        // pos 0 — ora corrente
        if (forecast.size() > 0) {
            var e     = forecast[0] as Dictionary;
            var wcode = e.get("weather_code") as Number?;

            // 2026-06-07: fix toString() su Number? — null check esplicito prima di toString()
            var temp0  = e.get("temperature")          as Number?;
            var perc0  = e.get("apparent_temperature") as Number?;
            var wind0  = e.get("wind_speed")           as Number?;
            var cloud0 = e.get("cloud_cover")          as Number?;

            _weatherDescr  = weatherDescription(wcode);
            _weatherTime   = extractTime(e.get("time") as String?);
            _termValue     = temp0  != null ? temp0.toString()  + "°"  : "n.d.";
            _termPercepita = perc0  != null ? perc0.toString()  + "°"  : "n.d.";
            _windValue     = wind0  != null ? wind0.toString()  + " ms" : "n.d.";
            _copValue      = cloud0 != null ? cloud0.toString() + "%"  : "n.d.";
            _weatherIcon   = loadWeatherIcon(wcode);
        }

        // pos 1 — +1h
        if (forecast.size() > 1) {
            var e     = forecast[1] as Dictionary;
            var wcode = e.get("weather_code") as Number?;
            var temp1 = e.get("temperature")          as Number?;
            var perc1 = e.get("apparent_temperature") as Number?;

            _weather1Descr  = weatherDescription(wcode);
            _weather1Icon   = loadWeatherIcon(wcode);
            _term1Value     = temp1 != null ? temp1.toString() + "°" : "n.d.";
            _term1Percepita = perc1 != null ? perc1.toString() + "°" : "n.d.";
        }

        // pos 2 — +2h
        if (forecast.size() > 2) {
            var e     = forecast[2] as Dictionary;
            var wcode = e.get("weather_code") as Number?;
            var temp2 = e.get("temperature")          as Number?;
            var perc2 = e.get("apparent_temperature") as Number?;

            _weather2Descr  = weatherDescription(wcode);
            _weather2Icon   = loadWeatherIcon(wcode);
            _term2Value     = temp2 != null ? temp2.toString() + "°" : "n.d.";
            _term2Percepita = perc2 != null ? perc2.toString() + "°" : "n.d.";
        }

        WatchUi.requestUpdate();
    }

    // ── loadWeatherIcon ───────────────────────────────────────
    // 2026-06-07: firma aggiornata a Number? — il null cade nell'else → wi_na
    function loadWeatherIcon(code as Number?) as BitmapResource? {
        var iconId;

        if      (code == 0)  { iconId = Rez.Drawables.wi_day_sunny;          }
        else if (code == 1)  { iconId = Rez.Drawables.wi_day_sunny_overcast;  }
        else if (code == 2)  { iconId = Rez.Drawables.wi_day_cloudy;          }
        else if (code == 3)  { iconId = Rez.Drawables.wi_cloudy;              }
        else if (code == 45) { iconId = Rez.Drawables.wi_day_fog;             }
        else if (code == 48) { iconId = Rez.Drawables.wi_day_haze;            }
        else if (code == 51) { iconId = Rez.Drawables.wi_day_sprinkle;        }
        else if (code == 53) { iconId = Rez.Drawables.wi_sprinkle;            }
        else if (code == 55) { iconId = Rez.Drawables.wi_rain_mix;            }
        else if (code == 61) { iconId = Rez.Drawables.wi_day_rain;            }
        else if (code == 63) { iconId = Rez.Drawables.wi_rain;                }
        else if (code == 65) { iconId = Rez.Drawables.wi_rain_wind;           }
        else if (code == 71) { iconId = Rez.Drawables.wi_day_snow;            }
        else if (code == 73) { iconId = Rez.Drawables.wi_snow;                }
        else if (code == 75) { iconId = Rez.Drawables.wi_snow_wind;           }
        else if (code == 80) { iconId = Rez.Drawables.wi_day_showers;         }
        else if (code == 81) { iconId = Rez.Drawables.wi_showers;             }
        else if (code == 82) { iconId = Rez.Drawables.wi_storm_showers;       }
        else if (code == 95) { iconId = Rez.Drawables.wi_thunderstorm;        }
        else                 { iconId = Rez.Drawables.wi_na;                  }

        return Application.loadResource(iconId) as BitmapResource;
    }

    // ── weatherDescription ────────────────────────────────────
    function weatherDescription(code as Number?) as String {
        if      (code == 0)  { return "Sole";    }
        else if (code == 1)  { return "Bello";   }
        else if (code == 2)  { return "Parz.";   }
        else if (code == 3)  { return "Nuv.";    }
        else if (code == 45) { return "Nebbia";  }
        else if (code == 48) { return "Foschia"; }
        else if (code == 51) { return "Piog.";   }
        else if (code == 53) { return "Piog.";   }
        else if (code == 55) { return "Misto";   }
        else if (code == 61) { return "Piog.";   }
        else if (code == 63) { return "Piog.";   }
        else if (code == 65) { return "Vento";   }
        else if (code == 71) { return "Neve";    }
        else if (code == 73) { return "Neve";    }
        else if (code == 75) { return "Bufera";  }
        else if (code == 80) { return "Rovs.";   }
        else if (code == 81) { return "Rovs.";   }
        else if (code == 82) { return "Temp.";   }
        else if (code == 95) { return "Tuoni";   }
        return "N/A";
    }

    // ── extractTime ───────────────────────────────────────────
    function extractTime(dt as String?) as String? {
        if (dt != null && dt.length() >= 16) { return dt.substring(11, 16); }
        return null;
    }

    // ── variabile background (dichiarata per onHide) ──────────
    var _background as BitmapResource or Null = null;
}
