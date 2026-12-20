# Roblox Core Systems — Lite

Clean, production-minded **Luau modules** for the server systems every Roblox game needs. This is the **free lite edition**: a reliable DataStore layer and a currency system you can drop straight into a game.

> Written in strict Luau, fully commented, and built around Roblox's current data-handling best practices (UpdateAsync with `userIds` for right-to-be-forgotten, retries with backoff, autosave + save-on-leave + `BindToClose`).

## What's included (free)

| Module | What it does |
| --- | --- |
| **DataManager** | Loads/saves player data in a DataStore with automatic retries (exponential backoff), autosave, save-on-leave, and a final save on server shutdown. RTBF-safe keys (`Player_{UserId}`). |
| **CurrencyService** | A numeric currency wired into `leaderstats`, with safe `Add` / `TrySpend` / `Get`. Built on DataManager. |
| **Bootstrap** | Starts everything in the correct order. |

## Quick start

1. Copy the `CoreSystems` folder into `ServerScriptService`.
2. Edit `DEFAULT_DATA` in `DataManager.luau` to match your game.
3. The `Bootstrap` script starts it all. Then from any server script:

```lua
local DataManager = require(game.ServerScriptService.CoreSystems.DataManager)
local CurrencyService = require(game.ServerScriptService.CoreSystems.CurrencyService)

local profile = DataManager.WaitForProfile(player)
print(profile.Data.Coins)          -- read

CurrencyService.Add(player, 100)   -- earn
if CurrencyService.TrySpend(player, 50) then
    -- player could afford it; give them the item
end
```

4. In **Creator Hub → Data Stores → Right to be forgotten**, register the key template `Player_{UserId}` so player-deletion requests are honoured automatically.

> DataStores only work in a **published** place with **Studio API access** enabled (Game Settings → Security).

## Lite vs. the full pack

The lite DataManager is deliberately simple. The **full Core Systems Pack** adds the production pieces that matter at scale:

- 🔒 **Session locking** — stops two live servers writing the same player at once (the #1 cause of **data loss / item duplication**). This is the big one.
- 🛒 **ShopService** — `MarketplaceService` developer-product purchases with **PurchaseId de-duplication** and correct `ProcessReceipt` handling (idempotent, `NotProcessedYet` on failure) so players are never double-charged or double-granted.
- 🏆 **GlobalLeaderboard** — `OrderedDataStore` top-N leaderboard keyed by UserId.
- 🎁 **DailyReward** — 24-hour rewards with streaks and a grace window.

👉 **Get the full pack:** [Gumroad](https://raindrop4003.gumroad.com/l/pvkas) · [itch.io](https://rayyanshajahan.itch.io/roblox-core-systems-pack)

## License

[MIT](LICENSE) — free to use in personal and commercial projects. Attribution appreciated but not required.

---

Made by [Rayyan Shajahan](https://github.com/RayyanShajahan).
