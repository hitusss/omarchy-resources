# Resources

Resources is an [Omarchy](https://omarchy.org) bar widget that shows CPU, GPU, memory, and disk usage.

![CPU, GPU, memory, and disk readings in the Omarchy bar](screenshot.png)

Each reading changes from the normal text color to yellow, orange, and red as usage rises.

## Requirements

- Omarchy with shell plugin support
- An NVIDIA GPU with `nvidia-smi` for GPU readings. Without it, the GPU shows `–` and everything else still works.
- An Intel or AMD CPU with the `coretemp` or `k10temp` sensor for the CPU temperature

## Installation

```bash
omarchy plugin add https://github.com/hitusss/omarchy-resources.git --enable
```

## Usage

- **Left-click** opens a card with temperatures, video memory, and every local disk.
- **Right-click** opens `btop`.

CPU, GPU, and memory update every 2 seconds. Disks update every 30 seconds.

## Update or remove

```bash
omarchy plugin update hitusss.resources
omarchy plugin remove hitusss.resources
```

## Development

Clone the repository and link it into the plugins folder:

```bash
ln -s "$PWD" ~/.config/omarchy/plugins/hitusss.resources
```

The shell does not watch linked folders for changes. After an edit, reload and check the plugin:

```bash
omarchy-shell shell reloadPlugins
omarchy plugin validate .
omarchy agent look plugin .
```

## License

[MIT](LICENSE)
