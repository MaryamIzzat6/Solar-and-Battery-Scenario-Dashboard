# Solar & Battery Scenario Dashboard

How much can solar energy improve the performance of an electrical distribution network, and what happens when the sun goes down?

**[View Interactive Dashboard](https://maryam-izzat-feeder-study.netlify.app/)**

I developed an interactive dashboard to explore how different levels of solar generation and battery storage affect voltage performance across a 33-bus electrical distribution network.

Using MATLAB and MATPOWER, I conducted 35,040 hourly power-flow simulations to compare four solar scenarios over a full synthetic year. I also investigated whether battery storage could address voltage problems that remained during evening hours.

## Why I Built It

I wanted to understand how renewable energy integration affects electricity distribution and how simulation results can support infrastructure planning decisions.

I also wanted to make the analysis accessible to users who may have little experience with MATLAB or electrical network modeling.

The interactive dashboard allows users to explore scenarios, compare results, and evaluate the trade-offs associated with different energy configurations.

## Dashboard Features

- **Scenario Analysis** — Compare different levels of solar generation and battery storage.
- **Custom Data Uploads** — Upload supported network data and hourly demand profiles.
- **Voltage Monitoring** — Identify voltage violations across the distribution network.
- **Battery Analysis** — Explore charging and discharging strategies.
- **Results Visualization** — Compare network performance across scenarios.
- **Data Export** — Download simulation results for further analysis.

## Methodology

I used the 33-bus distribution test network available through MATPOWER to evaluate four solar capacity scenarios.

The annual analysis included:

- 8,760 hourly observations per scenario
- Four solar capacity scenarios
- 35,040 total power-flow simulations
- Solar installations at buses 18 and 33
- Voltage limits of 0.95 to 1.05 per unit
- Synthetic electricity demand and solar generation profiles

An hour was classified as a low-voltage hour if at least one bus fell below the minimum voltage threshold.

## Simulation Results

| Solar Capacity per Site | Low-Voltage Hours | Reduction from Baseline |
|---|---:|---:|
| No Solar | 4,052 | — |
| 0.3 MW | 2,615 | 35.5% |
| 0.6 MW | 1,964 | 51.5% |
| 0.9 MW | 1,756 | 56.7% |

## Key Findings

- Adding 0.6 MW of solar generation at each site reduced low-voltage hours by approximately 52%.
- Increasing solar capacity from 0.6 MW to 0.9 MW per site prevented an additional 208 low-voltage hours.
- All 35,040 annual simulations converged successfully.
- The lowest voltage occurred at 6 PM, when solar generation was unavailable.
- No high-voltage or assumed branch-loading violations occurred during the four annual solar scenarios.

The results showed diminishing improvements as solar capacity increased, while evening voltage problems remained.

## Battery Storage Analysis

To investigate the remaining voltage issues, I evaluated battery storage at buses 18 and 33.

Discharging 0.9 MW at each location restored voltage to the selected operating range during the worst-performing hour.

However, overnight charging introduced additional network constraints. A separate one-day simulation recorded eight hours above the assumed branch-loading limits and ten hours with low voltage.

This highlighted the importance of evaluating the complete battery charging and discharging cycle when considering energy storage investments.

## Planning Implications

The analysis illustrates how scenario modeling can support decisions about:

- Renewable energy integration
- Battery storage capacity and scheduling
- Electricity distribution infrastructure
- Network performance and operational constraints
- Additional testing before infrastructure investment

## Technical Challenges

One of the main challenges was translating thousands of hourly simulation results into a format that users could easily interpret and compare.

I developed a reusable scenario-running workflow and an interactive browser dashboard to simplify this process.

I used Claude Code and Codex to assist with development and implementation.

## Tools and Technologies

- **Programming:** MATLAB, JavaScript
- **Power-Flow Modeling:** MATPOWER
- **Web Development:** HTML, CSS, JavaScript
- **Data Analysis:** Scenario analysis and time-series analysis
- **Data Management:** CSV import and export
- **Deployment:** Netlify
- **AI-Assisted Development:** Claude Code and Codex

## Project Files

- [Interactive Dashboard](https://maryam-izzat-feeder-study.netlify.app/)
- [MATLAB Scenario Application](feeder_planning_app.m)
- [Hourly Input Profiles](input_profiles.csv)
- [Scenario Summary](scenario_summary.csv)
- [Hourly Simulation Results](hourly_results.csv)
- [Battery Charging Analysis Results](battery_charge_day_results.csv)

## How to Reproduce the Solar Analysis

1. Install MATLAB and add MATPOWER to the MATLAB path.
2. Download the repository files.
3. Open the project folder in MATLAB.
4. Run `feeder_planning_app.m`.
5. Select `input_profiles.csv` as the hourly input file.
6. Retain the default solar locations and capacity settings.
7. Click **Run batch study** to generate the results.

The interactive browser dashboard is hosted separately and can be explored without installing MATLAB.

## Limitations

This project uses a standard distribution test network, synthetic hourly profiles, and illustrative branch-loading limits.

The results demonstrate how different energy configurations affect a simulated network. Actual infrastructure planning would require verified utility data, equipment ratings, and additional engineering analysis.

The battery analysis is exploratory and does not establish a feasible long-term operating schedule.
