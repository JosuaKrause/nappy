# ci-local ends on a signal

**What there is:** when `tools/ci-local.sh`, which runs CI's checks on one's own computer, gets a signal (a `timeout` put around it, say), it does not end. Its loop on `wait` runs on without a pause and writes without end: 7.8 GB of log within minutes. Seen by the builder of pull request #2949.

**Built when:** a signal to the script ends the processes it started and then the script itself, and a test of the script sends one and sees that.
