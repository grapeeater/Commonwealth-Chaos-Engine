# Encounter library

All 21 recipes are implemented in `src/papyrus/CCE/Director.psc` (`Setup` and `Beat`). **None has
been verified in game** except the plain two-group battle used by `Custom` (run 01). The number is
what you pass to `cqf CCE_Director Trigger <n>`.

Tier controls frequency: minor encounters are common, medium less so, major ones are rare and have
a private cooldown four times the normal one.

| # | Name | Tier | What happens | Gates |
|---|---|---|---|---|
| 0 | Operation Skyfall | Major | 2-3 Brotherhood Vertibirds orbit; ~30 s later 5-7 synths relay in and fire on them; a Vertibird lands troops; up to 3 reinforcement waves. Before the Prydwen: a recon squad on foot is ambushed instead. | Brotherhood and Institute both still exist |
| 1 | Green Tide | Medium | Super Mutants (with hounds, sometimes a suicider) assault Gunners, Raiders or a Brotherhood position. | |
| 2 | Broken Arrow | Medium | Vertibird wreck and smoke; 3-4 survivors hold it against a hostile group. Reinforcements may come by air. | Prydwen has arrived |
| 3 | Feral Flood | Medium | 5-8 ferals hit scavengers, Minutemen, raiders, Gunners or a caravan. Ferals reinforce more readily than anyone else. | |
| 4 | Territorial Dispute | Minor | A raider gang defends a stash against a rival gang. | |
| 5 | Ghost Patrol | Minor | 3-4 synths relay in, walk a patrol and relay out after about three minutes. Neutral to you unless provoked. 25% chance they meet someone hostile. | Institute exists |
| 6 | Apex Predator | Medium | Two gangs are fighting; a Deathclaw, Yao Guai, Radscorpion or Mirelurk Hunter arrives ~40 s in. | Level 8+ |
| 7 | Last Stand | Medium | Minutemen and unarmed civilians hold a point against up to three waves. | |
| 8 | Highway Robbery | Minor | A trader, pack brahmin and guards walk into a raider or Gunner ambush. | |
| 9 | Total Anarchy | Major | Three factions converge from three directions. | Level 10+ |
| 10 | Search and Rescue | Medium | Dead Brotherhood patrol, and whatever killed them is still there. A rescue team arrives on foot or by Vertibird. | Brotherhood exists |
| 11 | Gunner Convoy | Medium | Gunners escort a brahmin through; 65% chance someone tries to take it. | |
| 12 | The Hunt | Minor | Gunners, Minutemen, raiders or the Brotherhood go after a dangerous creature. | |
| 13 | Supply Drop | Medium | A Vertibird lands two soldiers and crates under a flare; 65% chance a hostile group saw it. | Prydwen has arrived |
| 14 | The Cleanup Crew | Minor | Scavengers, Gunners, the Brotherhood or synths arrive at the site of a recent battle. | A battle within the last 8 game hours, 2,500-9,000 units away |
| 15 | Night Terrors | Minor | One of: a feral pack, a Children of Atom procession, an insect swarm, a lone apex predator on the move. | 21:00-05:00 |
| 16 | False Alarm | Minor | Explosions that turn out to be scavengers amusing themselves; a "horde" of radroaches; a flare over one calm brahmin; a stampede with nothing behind it. | |
| 17 | Unlikely Allies | Medium | Two gangs are fighting when something worse arrives. They stop shooting each other until it is dead, then resume. | Level 8+ |
| 18 | Wasteland Wildlife | Minor | Dogs running down radstags; a radscorpion in a mole rat colony; a pack worrying a Yao Guai. | |
| 19 | Wasteland Exodus | Minor | Civilians run from pursuers; 45% chance Minutemen or the Brotherhood step in. | |
| 20 | Synth Infiltration | Medium | Raiders hit a caravan. Mid-fight one of the caravan guards relays out and comes back as a synth with an extraction team. | Institute exists |

## Shared mechanics

- **Reinforcements.** Every 20 s of fighting, a side at half strength or less may get 2-4 more
  (ferals 55%, Institute 45%, Brotherhood 35%, others 30%), limited by the encounter's wave cap and
  the actor budget. Brotherhood reinforcements may arrive by Vertibird.
- **Complications.** Once per encounter there is a small chance (6 / 9 / 14% by tier, per roll) that
  an uninvited group or predator joins.
- **Emergency landing.** A Vertibird below 35% health lands and its whole crew gets out.
- **Weather.** Rain raises the odds of Feral Flood, Night Terrors and Wasteland Wildlife.
- **The Domino Effect.** Every finished battle is remembered (place, winner, loser, time). The
  Cleanup Crew is only eligible when there is such a site nearby, and is anchored on it.
- **Walking away.** More than 14,000 units from the fight, it is settled by a roll weighted by who
  had more left, remembered, and removed.

## Ideas not built

Faction leaders with bodyguards, hostage rescue, prison breaks, artillery support, survivors who
regroup and come back, legendary creature migrations, peaceful faction meetings, and persistent
named survivors. Kits for Far Harbor and Nuka-World factions.
