export function pad2(n: number): string {
  if (n < 10) {
    return `0${n}`;
  }
  return `${n}`;
}

export function pad4(n: number): string {
  if (n < 10) {
    return `000${n}`;
  }
  if (n < 100) {
    return `00${n}`;
  }
  if (n < 1000) {
    return `0${n}`;
  }
  return `${n}`;
}

export function formatDate(d: Date): string {
  return `${d.getFullYear()}-${pad2(d.getMonth() + 1)}-${pad2(d.getDate())}`;
}

export function todayString(): string {
  return formatDate(new Date());
}

export function nowText(): string {
  const d = new Date();
  return `${formatDate(d)} ${pad2(d.getHours())}:${pad2(d.getMinutes())}`;
}

export function parseDate(text: string): Date {
  const parts = text.split('-');
  const year = Number(parts[0]);
  const month = Number(parts[1]);
  const day = Number(parts[2]);
  return new Date(year, month - 1, day);
}

export function addDays(text: string, days: number): string {
  const date = parseDate(text);
  date.setDate(date.getDate() + days);
  return formatDate(date);
}

export function diffDays(start: string, end: string): number {
  const ms = parseDate(end).getTime() - parseDate(start).getTime();
  return Math.round(ms / 86400000);
}

export function isWeekend(text: string): boolean {
  const day = parseDate(text).getDay();
  return day === 0 || day === 6;
}

export function earliestSupplementDate(today: string): string {
  let cursor = today;
  let left = 3;
  while (left > 0) {
    cursor = addDays(cursor, -1);
    if (!isWeekend(cursor)) {
      left--;
    }
  }
  return cursor;
}

export function cents(n: number): number {
  return Math.round(n * 100) / 100;
}

export function money(n: number): string {
  const negative = n < 0;
  const fixed = Math.abs(n).toFixed(2);
  const bits = fixed.split('.');
  const whole = bits[0];
  let out = '';
  let count = 0;
  for (let i = whole.length - 1; i >= 0; i--) {
    out = whole.charAt(i) + out;
    count++;
    if (count % 3 === 0 && i !== 0) {
      out = ',' + out;
    }
  }
  const sign = negative ? '-' : '';
  return `${sign}${out}.${bits[1]}`;
}

export function compactText(raw: string): string {
  let out = '';
  const text = raw.trim();
  for (let i = 0; i < text.length; i++) {
    const ch = text.charAt(i);
    if (ch !== ' ' && ch !== '\t') {
      out = out + ch;
    }
  }
  return out;
}

export function isDateText(text: string): boolean {
  if (text.length !== 10) {
    return false;
  }
  const parts = text.split('-');
  if (parts.length !== 3) {
    return false;
  }
  const year = Number(parts[0]);
  const month = Number(parts[1]);
  const day = Number(parts[2]);
  if (Number.isNaN(year) || Number.isNaN(month) || Number.isNaN(day)) {
    return false;
  }
  if (month < 1 || month > 12 || day < 1 || day > 31) {
    return false;
  }
  const back = formatDate(new Date(year, month - 1, day));
  return back === text;
}

export function dateRange(start: string, end: string): string[] {
  const dates: string[] = [];
  if (start.length === 0 || end.length === 0 || end < start) {
    return dates;
  }
  let cursor = start;
  while (cursor <= end) {
    dates.push(cursor);
    cursor = addDays(cursor, 1);
  }
  return dates;
}
