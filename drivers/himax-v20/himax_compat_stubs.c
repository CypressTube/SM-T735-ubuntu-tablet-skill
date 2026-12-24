// SPDX-License-Identifier: GPL-2.0-only
// Minimal mainline bring-up stubs for optional Samsung factory-test features.
#include "himax_common.h"
int himax_set_ap_change_mode(int mode, int enable)
{
	pr_debug("himax: optional AP mode %d/%d ignored on mainline\n", mode, enable);
	return 0;
}
void himax_run_rawdata_all(struct himax_ts_data *data) { }
