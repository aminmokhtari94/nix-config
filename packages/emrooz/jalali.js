.pragma library

// Jalali <-> Gregorian conversion using the 33-year leap cycle.

const MONTHS = ["فروردین", "اردیبهشت", "خرداد", "تیر", "مرداد", "شهریور",
                "مهر", "آبان", "آذر", "دی", "بهمن", "اسفند"];
// Indexed by Date.getDay() (0 = Sunday).
const WEEKDAYS = ["یکشنبه", "دوشنبه", "سه‌شنبه", "چهارشنبه", "پنجشنبه", "جمعه", "شنبه"];
// Saturday first.
const WEEK_LETTERS = ["ش", "ی", "د", "س", "چ", "پ", "ج"];

function div(a, b) { return Math.trunc(a / b); }

function digits(value) {
    return String(value).replace(/[0-9]/g, d => "۰۱۲۳۴۵۶۷۸۹"[d]);
}

function fromGregorian(gy, gm, gd) {
    const before = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    const y = gm > 2 ? gy + 1 : gy;
    let days = 355666 + 365 * gy + div(y + 3, 4) - div(y + 99, 100)
             + div(y + 399, 400) + gd + before[gm - 1];
    let jy = -1595 + 33 * div(days, 12053);
    days %= 12053;
    jy += 4 * div(days, 1461);
    days %= 1461;
    if (days > 365) {
        jy += div(days - 1, 365);
        days = (days - 1) % 365;
    }
    return days < 186
        ? { y: jy, m: 1 + div(days, 31), d: 1 + days % 31 }
        : { y: jy, m: 7 + div(days - 186, 30), d: 1 + (days - 186) % 30 };
}

// Returns a Date at UTC midnight, so day arithmetic is free of DST jumps.
function toGregorian(jy, jm, jd) {
    const y = jy + 1595;
    const days = -355668 + 365 * y + div(y, 33) * 8 + div(y % 33 + 3, 4) + jd
               + (jm < 7 ? (jm - 1) * 31 : (jm - 7) * 30 + 186);
    // `days` counts from 0000-01-01 (proleptic Gregorian).
    return new Date(days * 86400000 - 62167219200000);
}

function shiftMonth(jy, jm, by) {
    const n = jy * 12 + jm - 1 + by;
    return { y: Math.floor(n / 12), m: n % 12 + 1 };
}

function monthLength(jy, jm) {
    const next = shiftMonth(jy, jm, 1);
    return Math.round((toGregorian(next.y, next.m, 1) - toGregorian(jy, jm, 1)) / 86400000);
}

function yearProgress(j) {
    const start = toGregorian(j.y, 1, 1);
    return (toGregorian(j.y, j.m, j.d) - start + 86400000) / (toGregorian(j.y + 1, 1, 1) - start);
}

// Cells for a Saturday-first month grid; null pads the days before the 1st.
function monthCells(jy, jm) {
    const lead = (toGregorian(jy, jm, 1).getUTCDay() + 1) % 7;
    const cells = Array(lead).fill(null);
    for (let d = 1; d <= monthLength(jy, jm); d++) {
        const g = toGregorian(jy, jm, d);
        cells.push({ day: d, gday: g.getUTCDate(), friday: g.getUTCDay() === 5 });
    }
    return cells;
}
