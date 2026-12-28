export const OPERATION_TIME_ZONE = 'America/Mexico_City';

const wallClockParts = new Intl.DateTimeFormat('en-CA', {
  timeZone: OPERATION_TIME_ZONE, year: 'numeric', month: '2-digit', day: '2-digit',
  hour: '2-digit', minute: '2-digit', second: '2-digit', hourCycle: 'h23',
});

// Mobile occurrence and completion timestamps are stored as UTC datetime2.
export function utcOperationValue(value: string | null | undefined): string | null {
  if (!value) return null;
  return /(?:Z|[+-]\d{2}:?\d{2})$/i.test(value) ? value : `${value}Z`;
}

// SQL datetime2 has no offset. Interpret it in the operation's local time zone.
export function operationTimestamp(value: string | null | undefined): number {
  if (!value) return NaN;
  if (/(?:Z|[+-]\d{2}:?\d{2})$/i.test(value)) return Date.parse(value);
  const match = /^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})(?::(\d{2})(?:\.(\d{1,7}))?)?$/.exec(value);
  if (!match) return NaN;
  const [, y, m, d, h, min, sec = '0', fraction = ''] = match;
  const wall = Date.UTC(+y, +m - 1, +d, +h, +min, +sec, +(fraction + '000').slice(0, 3));
  const check = new Date(wall);
  if (check.getUTCFullYear() !== +y || check.getUTCMonth() !== +m - 1 || check.getUTCDate() !== +d ||
      check.getUTCHours() !== +h || check.getUTCMinutes() !== +min || check.getUTCSeconds() !== +sec) return NaN;
  let instant = wall;
  for (let i = 0; i < 3; i++) {
    const parts = Object.fromEntries(wallClockParts.formatToParts(new Date(instant)).map((part) => [part.type, part.value]));
    const represented = Date.UTC(+parts['year'], +parts['month'] - 1, +parts['day'], +parts['hour'], +parts['minute'], +parts['second'], check.getUTCMilliseconds());
    const correction = wall - represented;
    instant += correction;
    if (correction === 0) return instant;
  }
  return NaN;
}
