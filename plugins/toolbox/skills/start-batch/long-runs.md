# Long unattended runs

Read before launching the batch's expensive run (a paid measurement, a long build). This is
where a batch dies.

- **Detach it from the session.** A job the session owns dies with the session.
  - Linux: `setsid -f sh -c '<cmd> > <log> 2>&1; touch <dir>/DONE' < /dev/null`
  - macOS (no `setsid`): `nohup sh -c '<cmd> > <log> 2>&1; touch <dir>/DONE' < /dev/null > /dev/null 2>&1 & disown`
- **Smoke it small first.** One item, one repeat, a throwaway output path. An invocation
  error found in 3 minutes beats one found in 3 hours.
- **Send it to a fresh output path** when a resumable trace sits beside the old one, or the
  harness reuses the very runs you are re-measuring.
- **Keep the machine awake, and check wall power.**
  - Linux: `systemd-inhibit --what=idle:sleep:handle-lid-switch --who=<job> --why=<reason> --mode=block sh -c 'while [ ! -e <dir>/DONE ]; do sleep 60; done'`,
    detached; read `/sys/class/power_supply/A*/online` and say if it is on battery.
  - macOS: `caffeinate -i -w <pid>`, detached; `pmset -g batt` for power.
- **Wait on a marker file, never on `pgrep -f <pattern>`.** A waiter whose own command line
  holds the pattern matches itself and never exits; `pkill -f` kills its caller the same way.
- **Write results somewhere a reboot keeps** (home directory, the repo's results folder),
  never `/tmp` or a session scratchpad. On a machine that may not last, push each branch as
  soon as it is committed.
- **A rate measured across a sleep is not a rate.** Mark the count and the clock at a known
  awake moment and re-derive.
- **Never wait on a remote job through the ssh that started it.** It can finish while that
  ssh never returns. Start it detached and poll the marker with short, separate calls:
  `ssh -n host 'setsid -f sh -c "<cmd> > <log> 2>&1; touch <dir>/DONE" < /dev/null > /dev/null 2>&1'`.
- **A measurement that holds is a result.** A re-run that finds the same number is the
  finding; record both readings.
