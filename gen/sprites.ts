import type { Trick } from '../types'

import { BOB, FLAP } from './frames.ts'

export type Mood = 'working' | 'awake' | 'asleep' | Trick

export const TICK_MS = 100

export const COLORS: Record<string, string> = {
  W: '#6d4fc2', // wing
  w: '#8466d8', // wing's leading edge
  b: '#9b7bea', // body
  e: '#ffe27a', // eye
  z: '#4a3391', // closed eye
  m: '#2b1a5c', // open mouth
  p: '#8a6a4f', // perch
  s: '#a9a3c4', // snore
  h: '#ff6b8f', // heart
  a: '#7fd4ff', // screech
}

// Every sprite is 17 pixels wide.
const pad = (rows: readonly string[]) => rows.map(row => `.${row}.`)
const overlay = (rows: readonly string[], art: readonly string[], left: number, top: number) =>
  rows.map((row, y) =>
    [...row].map((pixel, x) => {
      const over = art[y - top]?.[x - left]
      return over === undefined || over === '.' ? pixel : over
    }).join(''),
  )

// Awake: sitting up on its perch, wings folded.
const OPEN = pad([
  '......b.b......',
  '......bbb......',
  '.....bebeb.....',
  '....WbbbbbW....',
  '....WWbbbWW....',
  '....WWbbbWW....',
  '.....WbbbW.....',
  '......b.b......',
  '..ppppppppppp..',
])
const SHUT = OPEN.map(row => row.replace(/e/g, 'z'))

// Asleep: hanging upside down, with a Z drifting up beside it.
const HANGING = pad([
  '..ppppppppppp..',
  '......b.b......',
  '.....WbbbW.....',
  '....WWbbbWW....',
  '....WWbbbWW....',
  '....WbbbbbW....',
  '.....bzbzb.....',
  '.....bbbbb.....',
  '......b.b......',
])
const Z = ['ssss', '..s.', '.s..', 'ssss']

const HEART = ['h.h', 'hhh', '.h.']
const ARC_RIGHT = ['a.', '.a', '.a', 'a.']
const ARC_LEFT = ['.a', 'a.', 'a.', '.a']
const SCREAM = overlay(OPEN, ['m'], 8, 3)
const arcs = (rows: readonly string[], reach: number) =>
  overlay(overlay(rows, ARC_RIGHT, 12 + reach, 1), ARC_LEFT, 3 - reach, 1)

const LEVEL = FLAP[2]!
const EDGE_ON = LEVEL.map((_, y) => (y === 4 ? 'WWWWWWbbbbbWWWWWW' : '.'.repeat(17)))
const INVERTED = [...LEVEL].reverse()
// One wing up while the other is down.
const lean = (left: number, right: number) =>
  FLAP[left]!.map((row, y) => row.slice(0, 8) + FLAP[right]![y]!.slice(8))

type Act = {
  frames: readonly (readonly string[])[]
  /** How far down each frame sits, in character cells. */
  drop?: readonly number[]
  frameAt: (count: number) => number
  /** Ticks until the act repeats. */
  cycle: number
  /** The frame held while the person asks for less motion. */
  still: number
}

const every = (ticks: number, length: number) => (count: number) => Math.floor(count / ticks) % length

export const ACTS: Record<Mood, Act> = {
  working: { frames: FLAP, drop: BOB, frameAt: every(1, FLAP.length), cycle: FLAP.length, still: 2 },
  // A quick blink every few seconds.
  awake: { frames: [OPEN, SHUT], frameAt: count => (count % 45 >= 43 ? 1 : 0), cycle: 45, still: 0 },
  asleep: {
    frames: [HANGING, ...[5, 3, 1].map(top => overlay(HANGING, Z, 13, top))],
    frameAt: every(12, 4), cycle: 48,
    still: 0,
  },
  fly: { frames: FLAP, drop: BOB, frameAt: every(1, FLAP.length), cycle: FLAP.length, still: 2 },
  flip: {
    frames: [LEVEL, EDGE_ON, INVERTED, EDGE_ON],
    drop: [0.3, 0.1, 0, 0.1],
    frameAt: every(2, 4), cycle: 8,
    still: 2,
  },
  dance: {
    frames: [lean(0, 4), lean(2, 2), lean(4, 0), lean(2, 2)],
    drop: [0.3, 0, 0.3, 0],
    frameAt: every(3, 4), cycle: 12,
    still: 0,
  },
  love: {
    frames: [5, 4, 3, 2, 1, 0].map(top =>
      overlay(overlay(OPEN, HEART, 13, top), HEART, 1, (top + 3) % 6),
    ),
    frameAt: every(3, 6), cycle: 18,
    still: 2,
  },
  screech: {
    frames: [SCREAM, arcs(SCREAM, 0), arcs(arcs(SCREAM, 0), 2), arcs(SCREAM, 2)],
    frameAt: every(2, 4), cycle: 8,
    still: 2,
  },
}
