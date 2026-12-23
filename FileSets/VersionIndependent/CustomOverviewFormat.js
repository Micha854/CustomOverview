// Display-only helpers. Invalid D-Bus values must never become zero.
function number(item) {
    if (!item || !item.valid || typeof item.value !== "number" || !isFinite(item.value))
        return null
    return item.value
}
function text(item, fallback) {
    if (!item || !item.valid || typeof item.value !== "string" || !item.value.trim())
        return fallback
    return item.value
}
function format(value, decimals, unit) {
    if (typeof value !== "number" || !isFinite(value))
        return "–"
    return value.toFixed(decimals).replace(".", ",") + (unit ? " " + unit : "")
}
function sum(items) {
    var total = 0
    var count = 0
    for (var i = 0; i < items.length; i++) {
        var n = number(items[i])
        if (n !== null) {
            total += n
            count++
        }
    }
    return count ? total : null
}
function signed(value, decimals, unit) {
    return (typeof value === "number" && value > 0 ? "+" : "") + format(value, decimals, unit)
}
function delta(minimum, maximum) {
    return (typeof minimum === "number" && typeof maximum === "number" &&
            isFinite(minimum) && isFinite(maximum) &&
            minimum > 0 && maximum >= minimum) ? (maximum - minimum) * 1000 : null
}
function validSoc(value) {
    return typeof value === "number" && isFinite(value) && value >= 0 && value <= 100
}
function serviceName(value) {
    return typeof value === "string" && /^com\.victronenergy\.battery\.[A-Za-z0-9_-]+(?:\.[A-Za-z0-9_-]+)*$/.test(value) ? value : ""
}
function batteryOrder(product) {
    var name = String(product || "").toLowerCase()
    return name.indexOf("pylon") >= 0 ? 0 : (name.indexOf("daly") >= 0 ? 1 : 2)
}
function guardColor(online, active, simulated, status) {
    if (!online || (active !== 0 && active !== 1)) return "#586876"
    if (active === 1) return "#a63e30"
    if (simulated === 1 || /Debug|Simulation|Warnung|Fehler/i.test(status)) return "#946219"
    if (active === 0 && simulated === 0 && status === "Normalbetrieb") return "#24634d"
    return "#586876"
}

// Nominal energy estimate for the parallel 48 V (15S LiFePO4) installation.
// Refuse the estimate if a device is offline, ambiguous, duplicated, or
// outside the 48 V voltage class. No guessed or silently partial totals.
function energyTotals(rows, referenceVoltage) {
    var unavailable = {capacity: null, stored: null}
    if (!rows || rows.length === 0 || referenceVoltage !== 48)
        return unavailable
    var full = 0, stored = 0, completeSoc = true, seen = {}
    for (var i = 0; i < rows.length; i++) {
        var b = rows[i]
        if (!b || !b.physical || !b.liveConnected || !serviceName(b.service) ||
            seen[b.service] || typeof b.capacityAh !== "number" ||
            !isFinite(b.capacityAh) || b.capacityAh <= 0 ||
            typeof b.liveVoltage !== "number" || !isFinite(b.liveVoltage) ||
            b.liveVoltage < 40 || b.liveVoltage > 60)
            return unavailable
        seen[b.service] = true
        var energy = b.capacityAh * referenceVoltage / 1000
        full += energy
        if (!validSoc(b.liveSoc)) completeSoc = false
        else stored += energy * b.liveSoc / 100
    }
    return {capacity: full, stored: completeSoc ? stored : null}
}
function shortBatteryName(label, product) {
    // Preserve user-defined names except for the two recognisable installations.
    if (/pylon/i.test(product) && /^Pylon Speicher(?: 9[,.]6\s*kWh)?$/i.test(label)) return "Pylontech"
    if (/daly/i.test(product) && /^DIY Speicher(?: 9[,.]6\s*kWh)?$/i.test(label)) return "DIY Speicher"
    return label || "Batterie"
}
function commonLimits(rows) {
    var min = null, resume = null, count = 0
    for (var i = 0; i < rows.length; i++) {
        var b = rows[i]
        if (!b || !b.monitored) continue
        if (!validSoc(b.minimum) || !validSoc(b.resume)) return null
        if (count && (b.minimum !== min || b.resume !== resume)) return null
        min = b.minimum; resume = b.resume; count++
    }
    return count ? {minimum: min, resume: resume} : null
}
function flowActive(watts) {
    return typeof watts === "number" && isFinite(watts) && Math.abs(watts) > 5
}
function flowStep(watts) {
    if (!flowActive(watts)) return 0
    return 0.021 + 0.039 * Math.min(Math.abs(watts) / 3000, 1)
}

// German thousands/decimal separator. Preserve the existing unknown marker.
function grouped(value, decimals, unit, plus) {
    if (typeof value !== "number" || !isFinite(value)) return "–"
    var parts = Math.abs(value).toFixed(decimals).split(".")
    var sign = value < 0 ? "-" : plus && value > 0 ? "+" : ""
    return sign + parts[0].replace(/\B(?=(\d{3})+(?!\d))/g, ".") +
           (parts.length > 1 ? "," + parts[1] : "") + (unit ? " " + unit : "")
}
function validYield(n) { return typeof n === "number" && isFinite(n) && n >= 0 }
function validCell(n) { return typeof n === "number" && isFinite(n) && n > 0 && n <= 6 }

// Sources have an array of day values, index 0 = device's current day.
// Distinguish missing history from genuine zero and flag partial sums.
function solarDays(sources, length) {
    length = length || 7
    var days = []
    for (var d = 0; d < length; d++) {
        var sum = 0, found = 0
        for (var s = 0; s < sources.length; s++) {
            var n = sources[s].days[d]
            if (validYield(n)) { sum += n; found++ }
        }
        days.push({value: found ? sum : null, count: found,
                   partial: found > 0 && found < sources.length})
    }
    return days
}
function solarWeek(days) {
    var sum = 0, found = 0, incomplete = false
    for (var d = 0; d < days.length; d++) {
        if (validYield(days[d].value)) { sum += days[d].value; found++ }
        else incomplete = true
        if (days[d].partial) incomplete = true
    }
    return {value: found ? sum : null, partial: incomplete, count: found}
}
function cellScale(cells, min, max) {
    var lo = validCell(min) ? min : Infinity
    var hi = validCell(max) ? max : -Infinity
    for (var i = 0; i < cells.length; i++) {
        if (!validCell(cells[i].v)) continue
        lo = Math.min(lo, cells[i].v); hi = Math.max(hi, cells[i].v)
    }
    if (!isFinite(lo) || !isFinite(hi) || hi < lo) return {lo: 0, hi: 1}
    // Avoid exaggerating very small differences or division by zero.
    return {lo: Math.max(0, Math.floor((lo - 0.005)*1000)/1000),
            hi: Math.max(hi + 0.005, lo + 0.025)}
}

// Average and maximum use complete, concluded controller days only.
function solarStats(days) {
    var count = 0, total = 0, best = null, bestDay = -1
    for (var i = 1; i < days.length; i++) {
        if (!validYield(days[i].value) || days[i].partial) continue
        count++; total += days[i].value
        if (best === null || days[i].value > best) { best = days[i].value; bestDay = i }
    }
    return {average: count ? total / count : null, best: best, bestDay: bestDay, count: count}
}
function solarColor(index) {
    var palette = ["#71b9e8", "#e5b969", "#89c8a9", "#a9a0d4", "#d59887", "#8dbdbf"]
    return palette[index % palette.length]
}
// Real values only; independent of the BMS-reported min/max.
function cellExtremes(cells) {
    var lo = null, hi = null
    for (var i = 0; i < cells.length; i++) {
        var v = cells[i].v
        if (!validCell(v)) continue
        if (lo === null || v < lo) lo = v
        if (hi === null || v > hi) hi = v
    }
    return {lo: lo, hi: hi}
}
function cellColor(v, extremes) {
    if (!validCell(v) || extremes.lo === null || extremes.hi === null ||
        Math.abs(extremes.hi - extremes.lo) < 0.0005) return "#63b5ed"
    if (Math.abs(v - extremes.lo) < 0.0005) return "#e4ae65"
    if (Math.abs(v - extremes.hi) < 0.0005) return "#78c6a1"
    return "#63b5ed"
}
function signedTotal(rows) {
    if (!rows || !rows.length) return null
    var total = 0, seen = {}
    for (var i = 0; i < rows.length; i++) {
        var b = rows[i]
        if (!b || !b.physical || !b.liveConnected || !serviceName(b.service) ||
            seen[b.service] || typeof b.livePower !== "number" || !isFinite(b.livePower))
            return null
        seen[b.service] = true
        total += b.livePower
    }
    return total
}
