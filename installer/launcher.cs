// "USB Speed Check.exe": opens window.ps1 beside it without ever showing a console window.
using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("USB Speed Check")]
[assembly: AssemblyProduct("USB Speed Check")]
[assembly: AssemblyCompany("BrMuster")]
[assembly: AssemblyCopyright("BrMuster")]
[assembly: AssemblyVersion("1.5.0.0")]
[assembly: AssemblyFileVersion("1.5.0.0")]

static class Launcher
{
    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr window, int command);

    static int Main()
    {
        // only one window: a second launch brings the first one forward
        bool first;
        using (Mutex only = new Mutex(true, "UsbSpeedCheckApp", out first))
        {
            if (first) return Run("window.ps1");
            foreach (Process other in Process.GetProcessesByName("powershell"))
                if (other.MainWindowTitle == "USB Speed Check")
                {
                    ShowWindow(other.MainWindowHandle, 9);   // 9 = restore if minimized
                    SetForegroundWindow(other.MainWindowHandle);
                }
            return 0;
        }
    }

    static int Run(string script)
    {
        try
        {
            string path = Path.Combine(AppDomain.CurrentDomain.BaseDirectory, script);
            ProcessStartInfo start = new ProcessStartInfo(
                Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\powershell.exe"),
                "-NoProfile -STA -ExecutionPolicy Bypass -File \"" + path + "\"");
            start.UseShellExecute = false;
            start.CreateNoWindow = true;
            start.RedirectStandardError = true;
            using (Process p = Process.Start(start))
            {
                string errors = p.StandardError.ReadToEnd();
                p.WaitForExit();
                if (p.ExitCode != 0) Report(errors);
                return p.ExitCode;
            }
        }
        catch (Exception e)
        {
            Report(e.ToString());
            return 1;
        }
    }

    static void Report(string details)
    {
        string folder = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "UsbSpeedCheck");
        string log = Path.Combine(folder, "error.log");
        string message = "Sorry, USB Speed Check ran into a problem.";
        try
        {
            Directory.CreateDirectory(folder);
            File.AppendAllText(log, DateTime.Now + Environment.NewLine + details + Environment.NewLine);
            message += "\n\nDetails were saved to:\n" + log;
        }
        catch (Exception) { }
        MessageBox.Show(message, "USB Speed Check", MessageBoxButtons.OK, MessageBoxIcon.Warning);
    }
}
