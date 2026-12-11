# Market

Market is a small Omarchy bar plugin for a quick look at markets without opening a separate app.

<img width="396" height="901" alt="image" src="https://github.com/user-attachments/assets/cd216d62-4407-4740-a66d-4aa055f6e251" />
<img width="397" height="487" alt="image" src="https://github.com/user-attachments/assets/18f4d94e-fd6e-4e89-a9b6-8b745e50888d" />






## Features

- **Market tab:** up to ten indexes or ETFs that you pick. It starts with the S&P 500, FTSE 100, DAX, WIG20 and SPDR MSCI World (SWRD.AS). Press **Edit** and click a star to add or remove one.
- **Currencies tab:** compares the Polish zloty, euro, US dollar, British pound, Swiss franc, Japanese yen and Chinese yuan. Choose your main currency at the top. A bar chart shows at a glance which of the others it gained or lost against, and graphs below show what one unit of it buys of each.
- **Commodities tab:** gold, silver, Brent oil and natural gas to start with. Press **Edit** to choose up to ten, including WTI oil, platinum, copper, wheat, corn, coffee, sugar and cocoa. Prices are for the nearest futures contract.
- **Graphs:** each item shows the last month and its percentage change, green where it is above where it started and red where it is below. The **Daily** switch changes every graph to the latest trading day. Hover over a graph to see the price at that date or time, and how much it had changed since the start of the graph.
- **Your order:** drag rows up or down to rearrange them.

Your lists, the order and the Daily switch are saved in `~/.config/omarchy/shell.json`.

Data updates when you open the dropdown, but only what is out of date: prices are reused for 5 minutes and exchange rates for an hour. **Refresh** downloads everything again, at most once every 30 seconds. If a source reports too many requests, it is left alone for 15 minutes. A date from an earlier day is shown in red, so Friday's closing price is not mistaken for a live Saturday price.

## Install

```sh
omarchy plugin add https://github.com/42matt/omarchy-plugin-market --enable
omarchy bar put 42matt.market --section right
```

## Update

```sh
omarchy plugin update 42matt.market
```

## Remove

```sh
omarchy plugin remove 42matt.market
```

## Data sources

| Data | Source |
|---|---|
| Indexes, commodities and SWRD.AS | Yahoo Finance |
| US-listed ETFs | Nasdaq, with Stooq and Yahoo Finance as fallbacks |
| Exchange rates | Frankfurter, with ExchangeRate-API as a fallback |
| Daily graphs | Yahoo Finance, in 15-minute steps |

An unavailable source is shown as unavailable rather than replaced with a made-up or undated price.

## Development

Run the tests with:

```sh
node --test test/*.test.js
```
