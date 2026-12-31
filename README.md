# Solar & Battery Scenario Dashboard

[**Explore the interactive dashboard**](https://maryam-izzat-feeder-study.netlify.app/)

How much can solar generation improve voltage on a distribution network, and what happens after sunset?

I ran 35,040 hourly power-flow simulations in MATLAB and MATPOWER on a 33-bus test network. Adding 0.6 MW of solar at each of two sites **reduced low-voltage hours by 51.5%**. The lowest voltage still occurred at 6 p.m., when solar output was zero.

## Annual solar comparison

I used the same 8,760 hours of synthetic demand and sunlight for each scenario. An hour counts once if any bus falls below 0.95 per unit, regardless of how many buses are affected.

| Solar capacity per site | Low-voltage hours | Hours avoided vs. baseline |
| --- | ---: | ---: |
| No solar | 4,052 | — |
| 0.3 MW | 2,615 | 1,437 |
| 0.6 MW | 1,964 | 2,088 |
| 0.9 MW | 1,756 | 2,296 |

Increasing capacity from 0.6 to 0.9 MW per site prevented another 208 low-voltage hours. That smaller gain led me to examine whether storage could help during the evening.

## The battery charging trade-off

In a separate one-day test, discharging 0.9 MW at each site restored voltage to the selected range at the worst hour. Charging at the same rate overnight introduced a problem. The [24-hour results](battery_charge_day_results.csv) show eight hours above the assumed line limits and ten hours with low voltage across the day.

I would test slower charging before recommending a repeating schedule. The model uses synthetic profiles and illustrative line limits, so these results cannot establish how much solar a real network can safely accommodate.

## Reproduce the solar study

1. Download the repository and add MATPOWER to your MATLAB path. Use a MATLAB version with UI support.
2. Open the project folder in MATLAB and run [feeder_planning_app](feeder_planning_app.m).
3. Choose [input_profiles.csv](input_profiles.csv). Keep the default buses 18 and 33, capacity of 0.6 MW per site, and multipliers of 0, 0.5, 1 and 1.5.
4. Select **Run batch study**. Compare the export with the [scenario summary](scenario_summary.csv) or [hourly results](hourly_results.csv).

The browser dashboard is hosted separately. The MATLAB app runs the annual solar comparison. The battery CSV comes from a separate experiment.

I used Codex and Claude Code to assist with development.
