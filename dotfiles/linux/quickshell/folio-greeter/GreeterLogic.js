.pragma library

var numbers = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"];

function spokenTime(date) {
    var minutes = Math.round((date.getHours() * 60 + date.getMinutes()) / 5) * 5;
    var hour = Math.floor(minutes / 60) % 24, past = minutes % 60;
    var steps = { 5: "five", 10: "ten", 15: "quarter", 20: "twenty", 25: "twenty-five", 30: "half" };
    function named(h) {
        h = h % 24;
        if (h === 0) return "midnight";
        if (h === 12) return "noon";
        return numbers[h % 12];
    }
    if (past === 0) {
        var whole = named(hour);
        return whole === "midnight" || whole === "noon" ? whole : whole + " o'clock";
    }
    if (past <= 30) return steps[past] + " past " + named(hour);
    return steps[60 - past] + " to " + named(hour + 1);
}

function sky(now, latitude) {
    var degrees = parseFloat(latitude);
    if (!isFinite(degrees))
        degrees = 50;
    else if (/s\s*$/i.test(String(latitude)))
        degrees = -Math.abs(degrees);
    var lat = degrees * Math.PI / 180;
    var start = new Date(now.getFullYear(), 0, 0);
    var day = Math.floor((now - start) / 86400000);
    var tilt = -23.44 * Math.cos(2 * Math.PI * (day + 10) / 365) * Math.PI / 180;
    var half = Math.acos(Math.max(-1, Math.min(1, -Math.tan(lat) * Math.tan(tilt)))) / Math.PI * 12;
    var winter = Math.max(new Date(now.getFullYear(), 0, 1).getTimezoneOffset(), new Date(now.getFullYear(), 6, 1).getTimezoneOffset());
    var noon = 12 + (winter - now.getTimezoneOffset()) / 60;
    var rise = noon - half, set = noon + half;
    var hour = now.getHours() + now.getMinutes() / 60 + now.getSeconds() / 3600;
    var up = hour >= rise && hour <= set;
    var night = 24 - (set - rise);
    var progress = up ? (hour - rise) / Math.max(set - rise, 0.01) : ((hour - set + 24) % 24) / Math.max(night, 0.01);
    var edge = Math.min(Math.abs(hour - rise), Math.abs(hour - set), 24 - Math.abs(hour - rise), 24 - Math.abs(hour - set));
    var light = Math.max(0, Math.min(1, 0.5 + (up ? 1 : -1) * edge / 1.5));
    if (half >= 12) { up = true; light = 1; progress = hour / 24; }
    if (half <= 0) { up = false; light = 0; progress = hour / 24; }
    var months = (now.getTime() - Date.UTC(2000, 0, 6, 18, 14)) / 86400000 / 29.530588853;
    return { progress: Math.max(0, Math.min(1, progress)), light: light, phase: months - Math.floor(months), rise: rise, set: set };
}
