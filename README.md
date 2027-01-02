# MX Tools installer for Q4OS

Installs the tools of MX Linux on Q4OS, for the Trinity and the Plasma desktop. The source of the tools themselves is in [mxtools-for-debian](https://github.com/q4os/mxtools-for-debian).

## Building

On Q4OS, in this folder:

```
sudo apt install build-essential
sudo apt build-dep ./
dpkg-buildpackage -b -uc -us
```

The build creates the Debian package and a `.qsi` file, the installer that Q4OS users start with a double click, in the parent folder. `debian/qinstaller*` holds the settings of the installer, see the [developer manual](https://www.q4os.org/dqa009.html).

## License

GNU GPL version 3 with additional terms, see [NOTICE](NOTICE) and [LICENSE](LICENSE).
