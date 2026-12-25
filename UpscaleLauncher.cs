using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Text.RegularExpressions;
using System.Windows.Forms;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new UpscaleForm());
    }
}

internal sealed class UpscaleForm : Form
{
    private const string HighPerformanceGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c";
    private string previousPlan;
    private readonly Label status;
    private readonly string appDir = AppDomain.CurrentDomain.BaseDirectory;

    public UpscaleForm()
    {
        Text = "Upscale";
        ClientSize = new Size(720, 470);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(19, 22, 29);
        ForeColor = Color.White;
        Font = new Font("Segoe UI", 9);

        var sidebar = new Panel { BackColor = Color.FromArgb(25, 29, 38), Location = new Point(0, 0), Size = new Size(190, 470) };
        var logo = new Label { Text = "UPSCALE", Font = new Font("Segoe UI", 19, FontStyle.Bold), ForeColor = Color.White, AutoSize = true, Location = new Point(22, 24) };
        var version = new Label { Text = "GAMING TOOLKIT  •  v1.1", Font = new Font("Segoe UI", 7, FontStyle.Bold), ForeColor = Color.FromArgb(125, 143, 167), AutoSize = true, Location = new Point(24, 59) };
        var sideText = new Label { Text = "SCALING\nFRAME GENERATION\nGAME PROFILES\nFPS TOOLS", Font = new Font("Segoe UI", 9, FontStyle.Bold), ForeColor = Color.FromArgb(150, 164, 184), AutoSize = true, Location = new Point(25, 125) };
        var sidebarFoot = new Label { Text = "Windows 10 / 11\nPowered by FlowScale", Font = new Font("Segoe UI", 8), ForeColor = Color.FromArgb(105, 119, 139), AutoSize = true, Location = new Point(24, 408) };
        sidebar.Controls.AddRange(new Control[] { logo, version, sideText, sidebarFoot });

        var title = new Label { Text = "Gaming image toolkit", Font = new Font("Segoe UI", 18, FontStyle.Bold), ForeColor = Color.White, AutoSize = true, Location = new Point(222, 27) };
        var subtitle = new Label { Text = "Upscaling and frame generation for windowed games", Font = new Font("Segoe UI", 9), ForeColor = Color.FromArgb(161, 173, 190), AutoSize = true, Location = new Point(224, 63) };

        var enginePanel = MakePanel(220, 105, 470, 135);
        var engineTitle = new Label { Text = "SCALING ENGINE", Font = new Font("Segoe UI", 9, FontStyle.Bold), ForeColor = Color.FromArgb(123, 169, 235), AutoSize = true, Location = new Point(18, 15) };
        var engineDesc = new Label { Text = "Open the FlowScale engine to select a game window,\nchoose an upscaler and configure frame generation.", Font = new Font("Segoe UI", 9), ForeColor = Color.Gainsboro, AutoSize = true, Location = new Point(18, 43) };
        var launch = MakeButton("OPEN SCALING ENGINE", 18, 91, 430, 32);
        launch.Click += (s, e) => LaunchEngine();
        enginePanel.Controls.AddRange(new Control[] { engineTitle, engineDesc, launch });

        var toolsPanel = MakePanel(220, 255, 470, 124);
        var toolsTitle = new Label { Text = "SAFE WINDOWS TWEAKS", Font = new Font("Segoe UI", 9, FontStyle.Bold), ForeColor = Color.FromArgb(123, 169, 235), AutoSize = true, Location = new Point(18, 14) };
        var optimize = MakeButton("APPLY GAMING POWER PLAN + FORTNITE PRIORITY", 18, 43, 430, 32);
        var undo = MakeButton("RESTORE PREVIOUS POWER PLAN", 18, 82, 430, 28);
        optimize.Click += (s, e) => ApplyOptimizations();
        undo.Click += (s, e) => Undo();
        toolsPanel.Controls.AddRange(new Control[] { toolsTitle, optimize, undo });

        status = new Label { Text = "Ready. Start the scaling engine to configure a game.", Font = new Font("Segoe UI", 8), ForeColor = Color.LightGreen, AutoSize = false, Location = new Point(222, 397), Size = new Size(470, 24) };
        var warning = new Label { Text = "GT 740M tip: test scaling first; keep Frame Generation OFF initially. Capture overlays may conflict with online anti-cheat.", Font = new Font("Segoe UI", 8), ForeColor = Color.FromArgb(230, 190, 120), AutoSize = false, Location = new Point(222, 426), Size = new Size(475, 34) };

        Controls.AddRange(new Control[] { sidebar, title, subtitle, enginePanel, toolsPanel, status, warning });
    }

    private static Panel MakePanel(int x, int y, int w, int h)
    {
        return new Panel { Location = new Point(x, y), Size = new Size(w, h), BackColor = Color.FromArgb(31, 36, 46), BorderStyle = BorderStyle.FixedSingle };
    }

    private static Button MakeButton(string text, int x, int y, int w, int h)
    {
        return new Button { Text = text, Location = new Point(x, y), Size = new Size(w, h), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(51, 111, 190), ForeColor = Color.White, Font = new Font("Segoe UI", 8, FontStyle.Bold), Cursor = Cursors.Hand };
    }

    private void LaunchEngine()
    {
        string engine = Path.Combine(appDir, "FlowScale.exe");
        if (!File.Exists(engine))
        {
            MessageBox.Show("FlowScale.exe не найден. Распакуйте Upscale-Windows-x64.zip целиком, сохранив папку shaders рядом с программой.", "Upscale", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            return;
        }
        try
        {
            Process.Start(new ProcessStartInfo { FileName = engine, WorkingDirectory = appDir, UseShellExecute = true });
            status.Text = "FlowScale запущен. Выберите окно игры внутри открывшегося окна.";
        }
        catch (Exception ex)
        {
            status.Text = "Не удалось запустить FlowScale: " + ex.Message;
        }
    }

    private static string RunPowerCfg(string args)
    {
        using (var p = new Process())
        {
            p.StartInfo = new ProcessStartInfo { FileName = "powercfg.exe", Arguments = args, UseShellExecute = false, CreateNoWindow = true, RedirectStandardOutput = true, RedirectStandardError = true };
            p.Start();
            string output = p.StandardOutput.ReadToEnd();
            p.WaitForExit();
            return p.ExitCode == 0 ? output : "";
        }
    }

    private void ApplyOptimizations()
    {
        try
        {
            string active = RunPowerCfg("/getactivescheme");
            var match = Regex.Match(active, @"([0-9a-fA-F]{8}-(?:[0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12})");
            if (match.Success) previousPlan = match.Groups[1].Value;

            string plans = RunPowerCfg("/list");
            if (plans.IndexOf(HighPerformanceGuid, StringComparison.OrdinalIgnoreCase) >= 0)
                RunPowerCfg("/setactive " + HighPerformanceGuid);

            bool raised = false;
            foreach (var p in Process.GetProcessesByName("FortniteClient-Win64-Shipping"))
            {
                try { p.PriorityClass = ProcessPriorityClass.AboveNormal; raised = true; }
                catch { }
            }
            status.Text = raised ? "Applied. Fortnite priority changed to Above Normal." : "Power plan applied if available. Launch Fortnite, then apply again for its priority.";
        }
        catch (Exception ex) { status.Text = "Optimization error: " + ex.Message; }
    }

    private void Undo()
    {
        if (String.IsNullOrEmpty(previousPlan))
        {
            status.Text = "No previous power plan was saved in this session.";
            return;
        }
        RunPowerCfg("/setactive " + previousPlan);
        status.Text = "Previous power plan restored.";
    }
}
