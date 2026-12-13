using System;
using System.Runtime.InteropServices;
using System.Text;

namespace UnityDesktopProbe
{
    public static class Launcher
    {
        private delegate bool WindowCallback(IntPtr window, IntPtr parameter);

        [DllImport("user32.dll")]
        private static extern bool EnumChildWindows(IntPtr window, WindowCallback callback, IntPtr parameter);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetWindowText(IntPtr window, StringBuilder text, int length);

        [DllImport("user32.dll", CharSet = CharSet.Unicode)]
        private static extern int GetClassName(IntPtr window, StringBuilder text, int length);

        [DllImport("user32.dll")]
        private static extern int GetDlgCtrlID(IntPtr window);

        [DllImport("user32.dll")]
        private static extern bool PostMessage(IntPtr window, uint message, IntPtr wParam, IntPtr lParam);

        public static bool ClickButton(IntPtr dialog, string buttonText)
        {
            const uint CommandMessage = 0x0111;
            IntPtr button = IntPtr.Zero;
            EnumChildWindows(dialog, delegate(IntPtr child, IntPtr unused) {
                var label = new StringBuilder(160);
                var kind = new StringBuilder(160);
                GetWindowText(child, label, label.Capacity);
                GetClassName(child, kind, kind.Capacity);
                if (kind.ToString().Equals("Button", StringComparison.OrdinalIgnoreCase)
                    && label.ToString().Replace("&", "") == buttonText)
                {
                    button = child;
                    return false;
                }
                return true;
            }, IntPtr.Zero);
            return button != IntPtr.Zero
                && PostMessage(dialog, CommandMessage, (IntPtr)GetDlgCtrlID(button), button);
        }
    }
}
