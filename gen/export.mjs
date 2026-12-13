// Writes sprites.json, the artwork the app reads, from the Claude mod's own drawings.
import { writeFileSync } from 'node:fs'
import { ACTS, COLORS } from './sprites.ts'
const acts = Object.fromEntries(Object.entries(ACTS).map(([mood, a]) => [mood, {
  frames: a.frames, drop: a.frames.map((_, i) => (a.drop?.[i] ?? 0) / 0.32),
  ticks: Array.from({ length: a.cycle }, (_, t) => a.frameAt(t)), still: a.still,
}]))
writeFileSync(process.argv[2], JSON.stringify({ colors: COLORS, acts }))
