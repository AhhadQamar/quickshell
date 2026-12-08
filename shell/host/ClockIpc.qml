// The IPC door to the clock (surfaces/clock) and to focus sessions.
//   qs ipc call clock toggle | open | close | show <timer|pomodoro|stopwatch|alarms>
//                     timer <minutes> | pomodoro | stopwatch | alarm <HH:MM>
//   timer      start a countdown of that many minutes
//   pomodoro   start or pause the Pomodoro
//   stopwatch  start or stop the stopwatch
//   alarm      add an alarm at that time (24-hour, "07:30")
//
//   qs ipc call focus toggle | start | stop | status
//   toggle     start a focus session (a Pomodoro), or pause the running one
//   start      start one now, ending a break early
//   stop       end the session and put the clock back to the full length
//   status     "off", or the phase and the time left ("focus 18:32")
// Toasts are held back while a focus session runs (Config.qml).
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Scope {
    // Touch Clocks at startup so its state loads and alarms ring even if the
    // bar's time-left chip is ever removed
    Component.onCompleted: Clocks.fresh()

    IpcHandler {
        target: "clock"

        function toggle(): void {
            SurfaceState.toggle("clock");
        }

        function open(): void {
            SurfaceState.open("clock");
        }

        function close(): void {
            if (SurfaceState.current === "clock")
                SurfaceState.close();
        }

        function show(which: string): void {
            SurfaceState.hint = which;
            SurfaceState.open("clock");
        }

        function timer(minutes: int): void {
            if (minutes < 1)
                return;
            Clocks.tmrSet(minutes * 60000);
            Clocks.tmrStart();
        }

        function pomodoro(): void {
            Clocks.pomToggle();
        }

        function stopwatch(): void {
            Clocks.swToggle();
        }

        function alarm(time: string): void {
            const m = /^(\d{1,2}):(\d{2})$/.exec(time.trim());
            if (m === null || Number(m[1]) > 23 || Number(m[2]) > 59)
                return;
            Alarms.add(Number(m[1]) * 60 + Number(m[2]), "");
        }
    }

    IpcHandler {
        target: "focus"

        function toggle(): void {
            if (Clocks.focusing)
                Clocks.pomPause();
            else
                start();
        }

        function start(): void {
            if (Clocks.pomPhase !== "focus")
                Clocks.pomSetPhase("focus");
            Clocks.pomStart();
        }

        function stop(): void {
            Clocks.pomReset();
        }

        function status(): string {
            return Clocks.pomRunning ? Clocks.pomPhase + " " + ClockFormat.fmt(Clocks.pomLeft) : "off";
        }
    }
}
