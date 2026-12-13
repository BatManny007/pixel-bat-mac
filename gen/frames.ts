export const WIDTH = 17
const HEIGHT = 10

// One pose per frame: the top row of each wing column, from body to tip.
// Down with the wing spread, then up with the tip trailing behind.
const POSES = [
  [3, 2, 1, 0, 0, 0],
  [3, 2, 2, 1, 1, 1],
  [3, 3, 3, 3, 3, 3],
  [3, 4, 4, 4, 5, 5],
  [4, 4, 5, 6, 7, 8],
  [3, 4, 4, 5, 6, 7],
  [3, 3, 3, 3, 4, 5],
  [3, 2, 2, 2, 2, 3],
]
// Membrane depth per column: the long ones are the points of the scallops.
const DEPTH = [3, 3, 4, 3, 3, 2]

const BODY = [
  '.b.b.',
  '.bbb.',
  'bebeb',
  'bbbbb',
  'bbbbb',
  '.bbb.',
]

const draw = (tops: readonly number[]): string[] => {
  const grid = Array.from({ length: HEIGHT }, () => Array<string>(WIDTH).fill('.'))

  tops.forEach((top, i) => {
    for (let d = 0; d < DEPTH[i]!; d++) {
      const row = grid[top + d]
      if (row !== undefined) row[5 - i] = row[11 + i] = d === 0 ? 'w' : 'W'
    }
  })
  BODY.forEach((line, y) =>
    [...line].forEach((pixel, x) => {
      if (pixel !== '.') grid[y + 1]![x + 6] = pixel
    }),
  )

  return grid.map(row => row.join(''))
}

export const FLAP = POSES.map(draw)
// The body rises as the wings push down and sinks as they lift.
export const BOB = [0.3, 0.25, 0.15, 0.05, 0, 0.05, 0.15, 0.25]
