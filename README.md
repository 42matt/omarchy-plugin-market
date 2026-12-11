# Market

Market is a small Omarchy bar plugin for a quick look at markets without opening a separate app. Its dropdown has two tabs:

- **Stocks:** up to ten indexes or ETFs that you pick. It starts with the S&P 500, FTSE 100, DAX, WIG20 and SPDR MSCI World (SWRD.AS). Press **Edit** and click a star to add or remove one.
- **PLN / currencies:** the value of one Polish zloty against major world currencies, including the Japanese yen and Chinese yuan.

Each item has a graph of the last month with its percentage change. The **Daily** switch changes every graph to the latest trading day. Drag rows up or down to reorder them. Your list, the order and the switch are saved in `~/.config/omarchy/shell.json`.

Each item shows the date of the data. A date from an earlier day is highlighted red, so a last close from Friday is not mistaken for a live Saturday price. Data updates when the dropdown opens, or when you press **Refresh**.

After trying it, share what worked and what you would like changed through the repository's GitHub feedback channel.

## Try it

For a quick visual check of the bar icon without installing the plugin, run:

```sh
omarchy agent look plugin .
```

To try the interactive dropdown from a local checkout, link it into Omarchy's plugin directory, reload plugins, and place the widget on the bar:

```sh
plugin="$HOME/.config/omarchy/plugins/42matt.market"
mkdir -p "$(dirname "$plugin")"
ln -s "$PWD" "$plugin"
omarchy-shell shell reloadPlugins
omarchy bar put 42matt.market --section right
```

To undo that local test, remove the copied plugin folder:

```sh
omarchy plugin remove 42matt.market --yes
```

If you added the widget to the bar, also remove its `42matt.market` entry from `bar.layout` in `~/.config/omarchy/shell.json`; Omarchy does not currently have a dedicated bar-remove command.

The plugin ID, `42matt.market`, is its Omarchy identifier; it does not dictate the GitHub repository name. Once published under the `42matt` account, install it with `omarchy plugin add <git-url> --enable`, then add it to the bar with `omarchy bar put 42matt.market --section right`.

## Data notes

Currency values are daily reference rates from Frankfurter, with ExchangeRate-API as a fallback. Stock values are daily closing prices or the latest price Yahoo Finance reports, from Nasdaq or Yahoo Finance. Daily graphs come from Yahoo Finance in 15-minute steps. An unavailable source is shown as unavailable rather than replaced with a made-up or undated price.

## Development

Run the tests with:

```sh
node --test test/*.test.js
```
