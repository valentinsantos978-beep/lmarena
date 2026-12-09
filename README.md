# R6 procedural walk animation

A dependency-free Roblox `LocalScript` that adds a smooth procedural idle/walk cycle for classic R6 characters.

## Install

1. In Roblox Studio, add a **LocalScript** under `StarterPlayer > StarterCharacterScripts` (recommended), or `StarterPlayer > StarterPlayerScripts`.
2. Copy `roblox/StarterCharacterScripts/R6RealisticWalk.client.lua` into it.
3. Set the test avatar to **R6** and press Play.

The script detects which of those two locations it is in. Under `StarterPlayerScripts`, it waits for the character and reconnects after respawn, so it will not look for a `Humanoid` inside `PlayerScripts`. On startup, the Output window should show `[R6RealisticWalk] custom procedural R6 animation v2 loaded ...`; if it does not, Studio is still running a different/older LocalScript.

The script animates the R6 `RootJoint`, `Neck`, shoulders, and hips locally. It replaces the default R6 idle/walk pose while active, flips the leg swing when walking backward, and leaves jump/fall/climb/swim/sit and Action-priority animations to Roblox. No uploaded animation asset or animation ID is needed.

### R6 knee limitation

A standard R6 leg is one rigid part attached at a single hip `Motor6D`; there is no knee joint to bend. This script animates the hips and adds a small lift illusion, but it does **not** create a true R15-style knee. Making the knee visibly bend requires splitting each leg into upper/lower geometry and building a custom rig (which can affect classic clothes and avatar appearance). The script intentionally avoids hidden extra geometry so it remains compatible with ordinary R6 avatars.

## Checks

Run the repository's source-level checks with:

```bash
python -m unittest discover -s tests -v
```

These checks verify the expected R6 joints, forward/backward gait handling, cleanup, and animation-state handoff. They cannot replace a visual Play test in Roblox Studio; the repository environment does not include the Roblox runtime.
