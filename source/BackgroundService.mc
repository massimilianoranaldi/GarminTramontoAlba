import Toybox.Application;
import Toybox.Background;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.System;

(:background)
class BackgroundService extends System.ServiceDelegate {

    function initialize() {ServiceDelegate.initialize(); }

    // Garmin chiama questo quando scatta il timer registrato con registerForTemporalEvent
    function onTemporalEvent() as Void {
        var now = System.getClockTime();
        System.println(getTimestamp()+"BackgroundService.onTemporalEvent — " + now.hour + ":" + now.min.format("%02d") + ":" + now.sec.format("%02d"));
        fetchMeteo();
    }

    // Garmin chiama questo quando il Background Service ha dati da passare alla view
    function onBackgroundData(data as Application.PersistableType) as Void {
    }

    // Chiamata HTTP al Worker
    function fetchMeteo() as Void {
        var lat = Application.Storage.getValue("lat") as String?;
        var lon = Application.Storage.getValue("lon") as String?;

        if (lat == null || lat.equals("180.00")) { lat = "45.46"; }
        if (lon == null || lon.equals("180.00")) { lon = "9.19"; }

//        var url = "http://localhost:8787?lat=" + lat + "&lon=" + lon; //PC locale
        var url = "https://meteo-garmin-worker.massimiliano-ranaldi.workers.dev?lat=" + lat + "&lon=" + lon; //prod

        System.println(getTimestamp()+"BackgroundService.fetchMeteo — " + url);

        var options = {
            :responseType => Communications.HTTP_RESPONSE_CONTENT_TYPE_JSON
        };

        Communications.makeWebRequest(url, null, options, method(:_onResponse)); //effettuo la chiamata con MIlano default se non c'è nulla
    }

    function _onResponse(responseCode as Number, data as Dictionary?) as Void {
        var now = System.getClockTime();

        System.println(getTimestamp()+"BackgroundService._onResponse: responseCode: " + responseCode);
        System.println(getTimestamp()+"BackgroundService._onResponse: data is null: " + (data == null));        
        System.println(getTimestamp()+"BackgroundService._onResponse: — HTTP " + responseCode + " — " + now.hour + ":" + now.min.format("%02d") + ":" + now.sec.format("%02d") + data);

        if (responseCode == 200 && data != null) {
            System.println(getTimestamp()+"BackgroundService._onResponse:  — OK, città: " + data.get("city"));
            Application.Storage.setValue("meteo", data);
        } else {
            System.println(getTimestamp()+"BackgroundService._onResponse: — errore");
        }

        Background.exit(data);
    }

}