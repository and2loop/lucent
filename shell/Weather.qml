// SPDX-License-Identifier: GPL-3.0-or-later
// Forecast from Open-Meteo. Nothing is asked until a city is typed or the IP
// lookup is switched on, and answers are cached on disk.

pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int validity: 30 * 60 * 1000
    property string label: "London"
    property real lat: 51.5074
    property real lon: -0.1278
    property bool locationManual: false
    // Looking the location up by IP address is opt-in: without it, and without a
    // manual location, no weather or location request leaves the machine.
    property bool byIp: false
    readonly property bool located: locationManual || byIp
    function setByIp(v) {
        byIp = v
        ipChoice.setText(v ? "1\n" : "0\n")
        if (v) {
            _instantLocation = 0
            _attemptLocation = 0
            aboutToOpen()
        } else if (!locationManual) {
            _forget()
        } else {
            _delete([folderCache + "/location.json"])
        }
    }
    function _forget() {
        hasData = false
        days = []
        instant = 0
        label = "London"
        lat = 51.5074
        lon = -0.1278
        _instantLocation = 0
        _forceRequest = false
        _failure = false
        status = "off"
        _delete([Theme.dirName + "/weather-cache.json", folderCache + "/location.json"])
    }
    property var _doomed: []
    function _delete(paths) {
        _doomed = _doomed.concat(paths)
        _sweep()
    }
    function _sweep() {
        if (remover.running || _doomed.length === 0)
            return
        remover.command = [Paths.rm, "-f", "--"].concat(_doomed)
        _doomed = []
        remover.running = true
    }
    Process {
        id: remover
        onExited: root._sweep()
    }

    // A city typed in Settings: looked up by name, so no IP lookup is involved.
    property string cityError: ""
    readonly property bool searching: geocoder.running
    function searchCity(name) {
        var q = String(name).trim()
        if (q.length < 2 || geocoder.running)
            return
        cityError = ""
        geocoder.command = [Paths.curl, "-sS", "-f", "--max-time", "6", "-G",
            "--data-urlencode", "name=" + q,
            "--data", "count=1&format=json&language=" + I18n.language,
            "https://geocoding-api.open-meteo.com/v1/search"]
        geocoder.running = true
    }
    Process {
        id: geocoder
        stdout: StdioCollector { id: outputCity }
        onExited: (code, outputState) => {
            if (code !== 0) {
                root.cityError = "offline"
                return
            }
            var found = null
            try {
                found = JSON.parse(outputCity.text).results[0]
            } catch (e) {
            }
            if (!found || !root._locationValid(found.latitude, found.longitude, found.name)) {
                root.cityError = "unknown"
                return
            }
            root._setCity(Number(found.latitude), Number(found.longitude), root._cityLabel(found))
        }
    }
    // "Birmingham, England": the region tells apart cities that share a name, and
    // the country stands in when the region is missing or called like the city.
    function _cityLabel(found) {
        var city = String(found.name).trim()
        var where = [found.admin1, found.country].map(p => String(p || "").trim()).find(p => p !== "" && p !== city)
        return (where ? city + ", " + where : city).substring(0, 80)
    }
    function _resetData() {
        hasData = false
        days = []
        instant = 0
        _failure = false
        _lastAttempt = 0
        status = ""
    }
    function _setCity(la, lo, cityName) {
        _resetData()
        lat = la
        lon = lo
        label = cityName
        locationManual = true
        _hasCache = true
        settings.setText(JSON.stringify({ lat: la, lon: lo, label: cityName }) + "\n")
        aboutToOpen()
    }
    function clearCity() {
        if (!locationManual)
            return
        cityError = ""
        locationManual = false
        settings.setText("{}\n")
        _forget()
        if (byIp) {
            _attemptLocation = 0
            aboutToOpen()
        }
    }
    FileView {
        id: ipChoice
        path: root._ini ? Theme.dirName + "/weather-ip" : ""
        printErrors: false
        onLoaded: {
            root.byIp = String(text()).trim() === "1"
            root._ipReady = true
        }
        onLoadFailed: root._ipReady = true
    }
    property bool _ipReady: false

    readonly property int validityLocation: 3 * 60 * 60 * 1000
    readonly property string folderCache: {
        var x = Quickshell.env("XDG_CACHE_HOME")
        if (x && String(x) !== "")
            return String(x) + "/lucent"
        var h = Quickshell.env("HOME")
        return (h ? String(h) : "") + "/.cache/lucent"
    }

    property string status: "isEmpty"
    property bool hasData: false
    property real instant: 0
    property real temperature: 0
    property real feel: NaN
    property int code: 0
    property bool isDay: true
    property real maxTemp: 0
    property real minTemp: 0
    property int rain: -1
    property real wind: -1
    property var days: []

    property real _requestedLat: 0
    property real _requestedLon: 0
    property real _dataLat: 0
    property real _dataLon: 0
    property real _instantLocation: 0
    property real _attemptLocation: 0
    property bool _forceRequest: false
    property real _lastAttempt: 0
    property bool _failure: false

    function isFresh() {
        return hasData && Date.now() - instant < validity
            && Math.abs(lat - _dataLat) < 0.1 && Math.abs(lon - _dataLon) < 0.1
    }

    function blurb(c) {
        if (c === 0) return I18n.t("weather.0")
        if (c === 1) return I18n.t("weather.1")
        if (c === 2) return I18n.t("weather.2")
        if (c === 3) return I18n.t("weather.3")
        if (c === 45 || c === 48) return I18n.t("weather.mist")
        if (c >= 51 && c <= 57) return I18n.t("weather.drizzle")
        if (c === 61 || c === 63 || c === 65 || c === 66 || c === 67) return c === 61 ? I18n.t("weather.rain_weak") : (c === 63 ? I18n.t("weather.rain") : I18n.t("weather.rain_strong"))
        if (c >= 71 && c <= 77) return I18n.t("weather.snow")
        if (c >= 80 && c <= 82) return I18n.t("weather.showers")
        if (c === 85 || c === 86) return I18n.t("weather.showers_snow")
        if (c >= 95) return I18n.t("weather.storm")
        return I18n.t("weather.variable")
    }
    function iconName(c, day) {
        if (c === 0 || c === 1) return day ? "sun" : "moon"
        if (c === 2) return day ? "partial" : "partialNight"
        if (c === 3) return "cloud"
        if (c === 45 || c === 48) return "mist"
        if (c >= 51 && c <= 67) return "rain"
        if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "snow"
        if (c >= 80 && c <= 82) return "rain"
        if (c >= 95) return "storm"
        return "cloud"
    }

    FileView {
        id: settings
        path: root._ipReady ? Theme.dirName + "/weather.json" : ""
        printErrors: false
        onLoaded: {
            try {
                var d = JSON.parse(text())
                var rawLat = d.lat !== undefined ? d.lat : d.latitude
                var rawLon = d.lon !== undefined ? d.lon : d.longitude
                var la = Number(rawLat)
                var lo = Number(rawLon)

                if (rawLat !== null && rawLon !== null && rawLat !== "" && rawLon !== ""
                        && isFinite(la) && isFinite(lo) && Math.abs(la) <= 90 && Math.abs(lo) <= 180) {
                    root.lat = la
                    root.lon = lo
                    root.label = d.label ? String(d.label) : (d.name ? String(d.name) : I18n.t("weather.my_city"))
                    root.locationManual = true
                }
            } catch (e) {
            }
            root._closeMenusThen()
        }
        onLoadFailed: root._closeMenusThen()
    }

    FileView {
        id: location
        path: root._hasLoc ? root.folderCache + "/location.json" : ""
        printErrors: false
        onLoaded: {
            try {
                var d = JSON.parse(text())
                if (!root.locationManual && root.byIp && root._locationValid(d.lat, d.lon, d.cityName) && isFinite(Number(d.t))) {
                    root.lat = Number(d.lat)
                    root.lon = Number(d.lon)
                    root.label = String(d.cityName)
                    root._instantLocation = Number(d.t)
                }
            } catch (e) {
            }
            root._hasCache = true
        }
        onLoadFailed: root._hasCache = true
    }
    Process {
        id: createFolder
        command: [Paths.mkdir, "-p", root.folderCache]
        onExited: location.setText(root._locationText)
    }
    property string _locationText: ""

    property bool _ini: false
    property bool _hasLoc: false
    property bool _hasCache: false
    function _closeMenusThen() {
        if (locationManual)
            _hasCache = true
        else
            _hasLoc = true
    }

    function _locationValid(la, lo, cityName) {
        var a = Number(la), b = Number(lo)
        return la !== null && lo !== null && la !== "" && lo !== "" && isFinite(a) && isFinite(b)
            && Math.abs(a) <= 90 && Math.abs(b) <= 180
            && cityName !== undefined && cityName !== null && String(cityName).trim() !== ""
    }

    function _geolocate() {
        if (!byIp || primaryGeolocator.running || fallbackGeolocator.running)
            return
        _attemptLocation = Date.now()
        primaryGeolocator.command = [Paths.curl, "-sf", "--max-time", "4", "https://get.geojs.io/v1/ip/geo.json"]
        primaryGeolocator.running = true
    }
    function _receiveLocation(text) {
        if (!byIp)
            return
        var d = JSON.parse(text)
        if (d.success === false)
            throw I18n.t("weather.no_location")
        var cityName = d.city ? String(d.city) : (d.region ? String(d.region) : "")
        if (!_locationValid(d.latitude, d.longitude, cityName))
            throw I18n.t("weather.location_bad")
        lat = Number(d.latitude)
        lon = Number(d.longitude)
        label = cityName.trim().substring(0, 60)
        _instantLocation = Date.now()
        _locationText = JSON.stringify({ t: _instantLocation, lat: lat, lon: lon, cityName: label })
        createFolder.running = true
    }

    function _endLocation() {
        if (_forceRequest) {
            _forceRequest = false
            query()
        } else {
            _resume()
        }
    }
    Process {
        id: primaryGeolocator
        stdout: StdioCollector { id: outputGeo1 }
        onExited: (code, outputState) => {
            try {
                if (code !== 0)
                    throw "curl " + code
                root._receiveLocation(outputGeo1.text)
                root._endLocation()
            } catch (e) {
                if (!root.byIp)
                    return
                fallbackGeolocator.command = [Paths.curl, "-sf", "--max-time", "4", "https://ipwho.is/"]
                fallbackGeolocator.running = true
            }
        }
    }
    Process {
        id: fallbackGeolocator
        stdout: StdioCollector { id: outputGeo2 }
        onExited: (code, outputState) => {
            try {
                if (code !== 0)
                    throw "curl " + code
                root._receiveLocation(outputGeo2.text)
            } catch (e) {

            }
            root._endLocation()
        }
    }

    FileView {
        id: cache
        path: root._hasCache ? Theme.dirName + "/weather-cache.json" : ""
        printErrors: false
        onLoaded: {
            try {
                var d = JSON.parse(text())
                if (root.located && Math.abs(d.lat - root.lat) < 0.1 && Math.abs(d.lon - root.lon) < 0.1)
                    root.apply(d.payload, Number(d.t), false, Number(d.lat), Number(d.lon))
            } catch (e) {
            }
            root._readyCache()
        }
        onLoadFailed: root._readyCache()
    }

    property bool _cacheReady: false
    property bool _pending: false
    function _readyCache() {
        _cacheReady = true
        if (_pending) {
            _pending = false
            aboutToOpen()
        }
    }

    function begin() {
        _ini = true
    }

    function apply(d, t, save, la, lo) {
        if (!d || !d.current || !isFinite(Number(d.current.temperature_2m))
                || d.current.temperature_2m === null || !isFinite(Number(d.current.weather_code)))
            throw I18n.t("weather.no_data")
        temperature = Number(d.current.temperature_2m)
        var st = d.current.apparent_temperature
        feel = st === null || st === undefined || !isFinite(Number(st)) ? NaN : Number(st)
        code = d.current.weather_code
        isDay = d.current.is_day === 1
        var mx = d.daily && d.daily.temperature_2m_max ? Number(d.daily.temperature_2m_max[0]) : NaN
        var mn = d.daily && d.daily.temperature_2m_min ? Number(d.daily.temperature_2m_min[0]) : NaN
        maxTemp = isFinite(mx) ? mx : temperature
        minTemp = isFinite(mn) ? mn : temperature
        var p = d.daily && d.daily.precipitation_probability_max ? d.daily.precipitation_probability_max[0] : null
        rain = p === null || p === undefined ? -1 : p
        days = _days(d)
        wind = days.length > 0 ? days[0].wind : -1
        instant = t
        _dataLat = la
        _dataLon = lo
        hasData = true
        status = "ok"
        if (save)
            cache.setText(JSON.stringify({ t: t, lat: la, lon: lo, payload: d }))
    }

    function _days(d) {
        var out = []
        var dd = d && d.daily ? d.daily : null
        if (!dd || !dd.time || !dd.time.length)
            return out
        for (var i = 0; i < dd.time.length && i < 7; i++) {
            var cod = dd.weather_code ? Number(dd.weather_code[i]) : NaN
            var mx = dd.temperature_2m_max ? Number(dd.temperature_2m_max[i]) : NaN
            var mn = dd.temperature_2m_min ? Number(dd.temperature_2m_min[i]) : NaN
            var pr = dd.precipitation_probability_max ? dd.precipitation_probability_max[i] : null
            var vi = dd.wind_speed_10m_max ? dd.wind_speed_10m_max[i] : null
            if (!isFinite(mx) || !isFinite(mn))
                continue
            out.push({
                date: String(dd.time[i]),
                code: isFinite(cod) ? cod : 3,
                maxTemp: mx,
                minTemp: mn,
                rain: pr === null || pr === undefined || !isFinite(Number(pr)) ? -1 : Math.round(Number(pr)),
                wind: vi === null || vi === undefined || !isFinite(Number(vi)) ? -1 : Math.round(Number(vi))
            })
        }
        return out
    }

    function keyName(f) {
        function two(n) { return (n < 10 ? "0" : "") + n }
        return f.getFullYear() + "-" + two(f.getMonth() + 1) + "-" + two(f.getDate())
    }

    function ofDate(c) {
        for (var i = 0; i < days.length; i++)
            if (days[i].date === c)
                return days[i]
        return null
    }

    function aboutToOpen() {
        begin()
        if (!_cacheReady) {
            _pending = true
            return
        }
        if (!located) {
            status = "off"
            return
        }
        var nowTime = Date.now()
        if (!locationManual && nowTime - _instantLocation >= validityLocation
                && nowTime - _attemptLocation > 60000) {
            _geolocate()
            return
        }
        _resume()
    }
    function _resume() {
        if (isFresh() || status === "loading")
            return
        if (_failure && Date.now() - _lastAttempt < 60000)
            return
        query()
    }

    function refresh() {
        if (!located || status === "loading" || primaryGeolocator.running || fallbackGeolocator.running
                || Date.now() - _lastAttempt < 15000)
            return
        if (locationManual) {
            query()
        } else {
            _lastAttempt = Date.now()
            _forceRequest = true
            _geolocate()
        }
    }

    function query() {
        if (curl.running || !located)
            return
        _lastAttempt = Date.now()
        _requestedLat = lat
        _requestedLon = lon
        status = "loading"
        curl.command = [Paths.curl, "-sS", "-f", "--max-time", "4",
            "https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
            + "&current=temperature_2m,weather_code,is_day,apparent_temperature"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,wind_speed_10m_max"
            + "&timezone=auto&forecast_days=7"]
        curl.running = true
    }

    Process {
        id: curl
        stdout: StdioCollector {
            id: outputName
        }
        onExited: (code, outputState) => {
            if (!root.located)
                return
            if (root._requestedLat !== root.lat || root._requestedLon !== root.lon) {
                root.status = ""
                root.aboutToOpen()
                return
            }
            try {
                if (code !== 0)
                    throw "curl " + code
                root.apply(JSON.parse(outputName.text), Date.now(), true, root._requestedLat, root._requestedLon)
                root._failure = false
            } catch (e) {
                root._failure = true
                root.status = "error"
            }
        }
    }
}
