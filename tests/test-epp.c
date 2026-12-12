/* Unit tests for the driver-dependent EPP rows in vpower.c. */
#define main vpower_application_main
#include "../vpower.c"
#undef main

static int failures;

static void expect_visibility(const char *driver, const char *available, gboolean expected)
{
    gboolean actual = epp_controls_visible(driver, available);
    if (actual != expected) {
        g_printerr("FAIL: driver=%s available=%s: expected %d, got %d\n",
                   driver ? driver : "NULL", available ? available : "NULL",
                   expected, actual);
        failures++;
    }
}

int main(void)
{
    const char *choices = "default performance balance_performance balance_power power custom dynamic";

    expect_visibility("amd-pstate-epp", choices, TRUE);
    expect_visibility("amd-pstate", choices, TRUE);
    expect_visibility("intel_pstate", choices, TRUE);
    expect_visibility("intel_cpufreq", choices, TRUE);
    expect_visibility("acpi-cpufreq", choices, FALSE);
    expect_visibility("amd-pstate-epp", "", FALSE);
    expect_visibility("amd-pstate-epp", NULL, FALSE);
    expect_visibility(NULL, choices, FALSE);

    if (failures) return 1;
    g_print("EPP visibility tests passed: pstate rows shown, acpi-cpufreq rows hidden.\n");
    return 0;
}
