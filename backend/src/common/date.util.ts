import { BadRequestException } from '@nestjs/common';

const DATE_ONLY_RE = /^\d{4}-\d{2}-\d{2}$/;
const TIME_RE = /^([01]\d|2[0-3]):[0-5]\d$/;

export function parseDateOnly(value: string): Date {
  if (!DATE_ONLY_RE.test(value)) {
    throw new BadRequestException('Date must use YYYY-MM-DD format');
  }
  const [y, m, d] = value.split('-').map(Number);
  const date = new Date(Date.UTC(y, m - 1, d));
  if (
    date.getUTCFullYear() !== y ||
    date.getUTCMonth() !== m - 1 ||
    date.getUTCDate() !== d
  ) {
    throw new BadRequestException(`Invalid calendar date: ${value}`);
  }
  return date;
}

export function parseOptionalDateOnly(
  value?: string | null,
): Date | null | undefined {
  if (value === undefined) return undefined;
  if (value === null || value === '') return null;
  return parseDateOnly(value);
}

export function formatDateOnly(date: Date): string {
  return date.toISOString().slice(0, 10);
}

export function isTimeString(value: string): boolean {
  return TIME_RE.test(value);
}

/**
 * Returns the UTC range [start, end) for a local calendar day.
 * tzOffsetMinutes is the number of minutes to ADD to UTC to obtain local time
 * (e.g. UTC+9 => 540, UTC-3 => -180).
 */
export function localDayRangeUtc(
  dateStr: string,
  tzOffsetMinutes = 0,
): { start: Date; end: Date } {
  const base = parseDateOnly(dateStr);
  const start = new Date(base.getTime() - tzOffsetMinutes * 60_000);
  const end = new Date(start.getTime() + 24 * 60 * 60 * 1000);
  return { start, end };
}

export function localTodayString(tzOffsetMinutes = 0): string {
  return new Date(Date.now() + tzOffsetMinutes * 60_000)
    .toISOString()
    .slice(0, 10);
}

export function minutesToTime(date: Date): string {
  return date.toISOString().slice(11, 16);
}
