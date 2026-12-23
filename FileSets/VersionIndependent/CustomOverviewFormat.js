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
