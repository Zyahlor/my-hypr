pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import QtPositioning

import qs.modules.common

Singleton {
    id: root

    // 10 minute
    readonly property int fetchInterval: Config.options.bar.weather.fetchInterval * 60 * 1000
    readonly property string city: Config.options.bar.weather.city
    readonly property bool useUSCS: Config.options.bar.weather.useUSCS
    property bool gpsActive: Config.options.bar.weather.enableGPS

    onUseUSCSChanged: root.getData()
    onCityChanged: root.getData()

    property var location: ({
        valid: false,
        lat: 0,
        lon: 0
    })

    readonly property bool showVisibleCity: true
    readonly property string visibleCity: root.data?.city ?? root.city

    property int _sunriseUnix: 0
    property int _sunsetUnix: 0
    readonly property string sunState: {
        const now = Math.floor(Date.now() / 1000);
        if (root._sunriseUnix > 0 && root._sunsetUnix > root._sunriseUnix) {
            return (now >= root._sunriseUnix && now <= root._sunsetUnix) ? "day" : "night";
        }
        const h = new Date().getHours();
        return (h >= 6 && h < 18) ? "day" : "night";
    }
    readonly property real sunProgress: {
        const now = Math.floor(Date.now() / 1000);
        if (root._sunriseUnix > 0 && root._sunsetUnix > root._sunriseUnix) {
            return Math.max(0, Math.min(1, (now - root._sunriseUnix) / (root._sunsetUnix - root._sunriseUnix)));
        }
        return 0.5;
    }

    readonly property real _moonAgeDays: {
        const synodic = 29.53058867;
        const ref = Date.UTC(2000, 0, 6, 18, 14, 0);
        const days = (Date.now() - ref) / 86400000;
        const mod = days % synodic;
        return mod < 0 ? mod + synodic : mod;
    }
    readonly property real moonIllumination: 0.5 * (1 - Math.cos(2 * Math.PI * root._moonAgeDays / 29.53058867))
    readonly property string moonPhaseName: {
        const p = root._moonAgeDays / 29.53058867;
        if (p < 0.0625 || p >= 0.9375) return "New Moon";
        if (p < 0.1875) return "Waxing Crescent";
        if (p < 0.3125) return "First Quarter";
        if (p < 0.4375) return "Waxing Gibbous";
        if (p < 0.5625) return "Full Moon";
        if (p < 0.6875) return "Waning Gibbous";
        if (p < 0.8125) return "Last Quarter";
        return "Waning Crescent";
    }

    function forceRefresh() {
        root.getData();
    }

    property var data: ({
        uv: 0,
        humidity: 0,
        sunrise: 0,
        sunset: 0,
        windDir: 0,
        wCode: 0,
        city: "",
        wind: "",
        precip: "",
        visib: "",
        press: "",
        temp: "",
        tempFeelsLike: "",
        tempMax: "",
        tempMin: "",
        hourly: [],
        forecast: [],
        lastRefresh: ""
    })

    function refineData(data) {
        let temp = {}
        const rainMm = data?.rain?.["1h"] || data?.rain?.["3h"] || 0
        const snowMm = data?.snow?.["1h"] || data?.snow?.["3h"] || 0

        temp.description = data?.weather?.[0]?.description || ""
        temp.cr = data?.clouds?.all !== undefined
            ? Math.round(data.clouds.all * 0.8) + "%"
            : "0%"
        temp.humidity = (data?.main?.humidity || 0) + "%"

        const fmt = (unix) => new Date(unix * 1000).toLocaleTimeString("en-US", {
            hour: "numeric",
            minute: "2-digit",
            second: "2-digit",
            hour12: true
        })

        root._sunriseUnix = data?.sys?.sunrise || 0
        root._sunsetUnix = data?.sys?.sunset || 0

        temp.sunrise = data?.sys?.sunrise ? fmt(data.sys.sunrise) : "0"
        temp.sunset  = data?.sys?.sunset  ? fmt(data.sys.sunset)  : "0"

        temp.windDir = data?.wind?.deg || 0
        temp.wCode = data?.weather?.[0]?.id || 0
        temp.city = data?.name || "City"

        if (root.useUSCS) {
            temp.wind = (data?.wind?.speed || 0) + " mph"
            temp.precip = ((rainMm + snowMm) * 0.0394).toFixed(2) + " in"
            temp.visib = ((data?.visibility || 0) / 1609).toFixed(1) + " mi"
            temp.press = (data?.main?.pressure || 0) + " hPa"
            temp.temp = Math.round(data?.main?.temp || 0) + "°F"
            temp.tempFeelsLike = Math.round(data?.main?.feels_like || 0) + "°F"
        } else {
            temp.wind = (data?.wind?.speed || 0) + " m/s"
            temp.precip = (rainMm + snowMm).toFixed(1) + " mm"
            temp.visib = ((data?.visibility || 0) / 1000).toFixed(1) + " km"
            temp.press = (data?.main?.pressure || 0) + " hPa"
            let roundedTemp = Math.round(data?.main?.temp || 0)
            let roundedFeels = Math.round(data?.main?.feels_like || 0)

            temp.temp = roundedTemp + "°C"
            temp.tempFeelsLike = roundedFeels + "°C"
        }

        temp.lastRefresh = DateTime.time + " • " + DateTime.date
        temp.hourly = root.data?.hourly ?? []
        temp.forecast = root.data?.forecast ?? []
        temp.tempMax = root.data?.tempMax ?? ""
        temp.tempMin = root.data?.tempMin ?? ""

        root.data = temp
    }

    function refineForecast(parsed) {
        const list = parsed?.list ?? []
        if (!Array.isArray(list) || list.length === 0) return

        const unit = root.useUSCS ? "°F" : "°C"
        const pad2 = n => (n < 10 ? "0" : "") + n
        const dayNames = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

        const hourly = list.slice(0, 8).map(item => {
            const d = new Date((item.dt || 0) * 1000)
            return {
                label: pad2(d.getHours()) + ":00",
                code: item?.weather?.[0]?.id || 800,
                isNight: item?.sys?.pod === "n",
                temp: Math.round(item?.main?.temp ?? 0) + unit
            }
        })

        const byDay = {}
        const dayOrder = []
        for (const item of list) {
            const d = new Date((item.dt || 0) * 1000)
            const key = d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate())
            if (!byDay[key]) {
                byDay[key] = { date: d, temps: [], codes: [] }
                dayOrder.push(key)
            }
            if (item?.main?.temp_max !== undefined) byDay[key].temps.push(item.main.temp_max)
            if (item?.main?.temp_min !== undefined) byDay[key].temps.push(item.main.temp_min)
            if (item?.main?.temp !== undefined) byDay[key].temps.push(item.main.temp)
            byDay[key].codes.push(item?.weather?.[0]?.id || 800)
        }

        const forecast = dayOrder.slice(0, 8).map(key => {
            const entry = byDay[key]
            const hi = Math.round(Math.max(...entry.temps))
            const lo = Math.round(Math.min(...entry.temps))
            const midCode = entry.codes[Math.floor(entry.codes.length / 2)] || 800
            return {
                dayName: dayNames[entry.date.getDay()],
                code: midCode,
                hi: hi + unit,
                lo: lo + unit
            }
        })

        const todayHi = forecast.length > 0 ? forecast[0].hi : ""
        const todayLo = forecast.length > 0 ? forecast[0].lo : ""

        root.data = Object.assign({}, root.data, {
            hourly: hourly,
            forecast: forecast,
            tempMax: todayHi,
            tempMin: todayLo
        })
    }

    function getData() {
        const defaultApiKey = "8b05d62206f459e1d298cbe5844d7d87"
        let apiKey = KeyringStorage.keyringData?.apiKeys?.openweather || defaultApiKey

        if (!apiKey || apiKey === "") {
            console.error("[WeatherService] Missing OpenWeather API key.")
            return
        }

        let units = root.useUSCS ? "imperial" : "metric"
        let query = (root.gpsActive && root.location.valid)
            ? `lat=${root.location.lat}&lon=${root.location.lon}`
            : `q=${formatCityName(root.city)}`
        let suffix = `${query}&units=${units}&appid=${apiKey}`

        fetcher.command[2] = `curl -s "https://api.openweathermap.org/data/2.5/weather?${suffix}"`
        fetcher.running = true

        forecastFetcher.command[2] = `curl -s "https://api.openweathermap.org/data/2.5/forecast?${suffix}"`
        forecastFetcher.running = true
    }

    function formatCityName(cityName) {
        return cityName.trim().split(/\s+/).join('+')
    }

    Component.onCompleted: {
        if (!root.gpsActive) return
        console.info("[WeatherService] Starting GPS service.")
        positionSource.start()
    }

    Process {
        id: fetcher
        command: ["bash", "-c", ""]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0)
                    return

                try {
                    const parsedData = JSON.parse(text)

                    if (parsedData.cod && parsedData.cod !== 200) {
                        console.error("[WeatherService] API error:", parsedData.message)
                        return
                    }

                    root.refineData(parsedData)
                } catch (e) {
                    console.error("[WeatherService] JSON parse error:", e.message)
                }
            }
        }
    }

    Process {
        id: forecastFetcher
        command: ["bash", "-c", ""]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.length === 0)
                    return

                try {
                    const parsedData = JSON.parse(text)
                    if (parsedData.cod && String(parsedData.cod) !== "200") {
                        console.error("[WeatherService] Forecast API error:", parsedData.message)
                        return
                    }
                    root.refineForecast(parsedData)
                } catch (e) {
                    console.error("[WeatherService] Forecast JSON parse error:", e.message)
                }
            }
        }
    }

    PositionSource {
        id: positionSource
        updateInterval: root.fetchInterval

        onPositionChanged: {
            if (position.latitudeValid && position.longitudeValid) {
                root.location.lat = position.coordinate.latitude
                root.location.lon = position.coordinate.longitude
                root.location.valid = true
                root.getData()
            } else {
                root.gpsActive = root.location.valid ? true : false
                console.error("[WeatherService] Failed to get GPS location.")
            }
        }

        onValidityChanged: {
            if (!positionSource.valid) {
                positionSource.stop()
                root.location.valid = false
                root.gpsActive = false
                console.error("[WeatherService] Could not acquire valid GPS backend.")
            }
        }
    }

    Timer {
        running: !root.gpsActive
        repeat: true
        interval: root.fetchInterval
        triggeredOnStart: !root.gpsActive
        onTriggered: root.getData()
    }
}