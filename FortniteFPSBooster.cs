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
        Application.Run(new BoosterForm());
    }
}

internal sealed class BoosterForm : Form
{
    private const string HighPerformanceGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c";
    private string previousPlan;
    private readonly Label status;

    public BoosterForm()
    {
        Text = "Fortnite FPS Booster";
        ClientSize = new Size(480, 300);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        StartPosition = FormStartPosition.CenterScreen;
        BackColor = Color.FromArgb(24, 27, 34);
        ForeColor = Color.White;

        var heading = new Label { Text = "FORTNITE FPS BOOSTER", Font = new Font("Segoe UI", 16, FontStyle.Bold), ForeColor = Color.White, AutoSize = true, Location = new Point(24, 20) };
        var info = new Label { Text = "Безопасные настройки Windows для игрового сеанса", Font = new Font("Segoe UI", 9), ForeColor = Color.Gainsboro, AutoSize = true, Location = new Point(26, 58) };
        var apply = MakeButton("ПРИМЕНИТЬ ОПТИМИЗАЦИЮ", 24, 100);
        var cleanup = MakeButton("ОЧИСТИТЬ СТАРЫЕ TEMP-ФАЙЛЫ", 24, 148);
        var undo = MakeButton("ОТМЕНИТЬ ИЗМЕНЕНИЯ", 24, 196);
        status = new Label { Text = "Готово. Перед изменениями закройте игру.", Font = new Font("Segoe UI", 9), ForeColor = Color.LightGreen, AutoSize = false, Location = new Point(26, 252), Size = new Size(430, 30) };
        apply.Click += (s, e) => ApplyOptimizations();
        cleanup.Click += (s, e) => CleanupTemp();
        undo.Click += (s, e) => Undo();
        Controls.AddRange(new Control[] { heading, info, apply, cleanup, undo, status });
    }

    private Button MakeButton(string text, int x, int y)
    {
        return new Button { Text = text, Location = new Point(x, y), Size = new Size(430, 38), FlatStyle = FlatStyle.Flat, BackColor = Color.FromArgb(45, 94, 155), ForeColor = Color.White, Font = new Font("Segoe UI", 9, FontStyle.Bold), Cursor = Cursors.Hand };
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
            status.Text = raised ? "Оптимизация применена. Приоритет Fortnite: Above Normal." : "План питания применён (если доступен). Запустите Fortnite.";
        }
        catch (Exception ex) { status.Text = "Ошибка: " + ex.Message; }
    }

    private void CleanupTemp()
    {
        string temp = Path.GetTempPath();
        if (MessageBox.Show("Удалить файлы старше 7 дней только из пользовательской папки TEMP? Открытые файлы будут пропущены.", "Подтверждение", MessageBoxButtons.YesNo, MessageBoxIcon.Warning) != DialogResult.Yes) return;
        int deleted = 0;
        try
        {
            foreach (string file in Directory.GetFiles(temp))
            {
                try { if (File.GetLastWriteTimeUtc(file) < DateTime.UtcNow.AddDays(-7)) { File.Delete(file); deleted++; } } catch { }
            }
            status.Text = "Удалено старых файлов: " + deleted + ".";
        }
        catch (Exception ex) { status.Text = "Ошибка очистки: " + ex.Message; }
    }

    private void Undo()
    {
        if (String.IsNullOrEmpty(previousPlan)) { status.Text = "Предыдущий план питания в этой сессии не сохранён."; return; }
        string result = RunPowerCfg("/setactive " + previousPlan);
        status.Text = "Предыдущий план питания восстановлен.";
    }
}
