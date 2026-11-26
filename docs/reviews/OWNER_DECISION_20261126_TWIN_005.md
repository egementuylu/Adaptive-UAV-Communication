# Owner decision: CP TWIN 005 (calmer hand, wrong-aircraft spells)

2026-11-26. Recorded by Claude (AI) from the owner's message in the project
chat. The decision takes effect when the owner merges the PR that contains
this file.

## Owner request (verbatim, 2026-11-26)

"el operatörü çok fazla titrasyon yapıyor. daha stabil aynı el hareketleri
gibi olması lazım. ve bazen uçağı başka bir uçakla karıştırıp anten
tuttuğumuzda oldu."

## Decisions

| Item | Effect |
|---|---|
| Calmer hand wobble (σ 2°, τ 4 s) for `legacy_manual` | design `W14-TWIN-V7.3` |
| Random wrong-aircraft spells while the UAV is in sight | design `W14-TWIN-V7.3`; that it happened USER_RECORDED, all parameters ASSUMED |
| One explicit demonstration spell in a separate scenario | design `W14-TWIN-V7.4` (default of `runDigitalTwin`) |

## Not decided here

- No claim about how often a spell happens in competition; the rate is ASSUMED.
- No change to the proposed system (tracker) or to any RFD900x value.
