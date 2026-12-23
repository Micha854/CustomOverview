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
