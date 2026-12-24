# TestEZ Companion Studio plugin

The Rojo project and scripts come from [tacheometry/testez-companion at 411b74c](https://github.com/tacheometry/testez-companion/tree/411b74c9028ec8eeeffab7923d6fcd9a4d0cd123/plugin) under [GPLv3](LICENSE.md). The repository's MIT license applies to the CLI.

On 2026-12-24 this fork changed `src/plugin.server.lua` to use `http://localhost:28859`, suppress routine connection failures and idle poll responses, and warn once per distinct unexpected error. Failed result uploads report the exception or HTTP status without interrupting polling.

`modules/testez/` contains the unmodified `src/`, `default.project.json` and [Apache 2.0 license](modules/testez/LICENSE) from [Roblox/testez at 25d957d](https://github.com/Roblox/testez/tree/25d957d4d5c4c02a52843ef43e72f21f973c2908), the revision pinned by the upstream plugin. These files are checked in so builds need no submodule checkout.

## Build

From the repository root with Rojo 7.7.0, run the following command.

```sh
rojo build plugin -o TestEZ_Companion.rbxm
```

For the source corresponding to a release, use the source archive for the same tag.
