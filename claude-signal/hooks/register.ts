import type { EngineInterface, Register, Timer } from 'claude-code'

// While any turn runs, a marker file is rewritten every few seconds. The app
// trusts only a fresh one, so a crash cannot leave the bat flapping.
const BEAT_MS = 3000

const turns = new Set<string>()
let marker: string | undefined
let beat: Timer | undefined

async function mark($: EngineInterface) {
  if (marker !== undefined) await $.fs.write(marker, '').catch(() => {})
}

async function begin($: EngineInterface, turnId: string) {
  turns.add(turnId)
  if (marker !== undefined) return
  const home = await $.env.get('HOME')
  if (home === undefined || marker !== undefined || turns.size === 0) return
  const name = turnId.replace(/[^\w-]/g, '_')
  marker = `${home}/Library/Application Support/Pixel Bat/working/${name}`
  beat = $.clock.every(BEAT_MS, () => void mark($))
  await mark($)
}

async function end($: EngineInterface, turnId: string) {
  turns.delete(turnId)
  if (turns.size === 0) await clear($)
}

async function clear($: EngineInterface) {
  beat?.cancel()
  const old = marker
  marker = undefined
  if (old !== undefined) await $.fs.remove(old).catch(() => {})
}

export const register: Register = on => {
  on('turn.start', async ($, e, next) => {
    await begin($, e.turnId)
    return next(e)
  })
  on('turn.complete', async ($, e, next) => {
    await end($, e.turnId)
    return next(e)
  })
  on('session.end', async ($, e, next) => {
    turns.clear()
    await clear($)
    return next(e)
  })
}
