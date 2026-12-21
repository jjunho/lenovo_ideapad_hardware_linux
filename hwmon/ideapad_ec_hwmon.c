// SPDX-License-Identifier: GPL-2.0-or-later
/*
 * ideapad_ec_hwmon - expose IdeaPad Slim 3 15ABR8 (82XM) EC fan/temp fields
 * FANS = EC RAM offset 0x06, CPUT = 0xB0, CPUS = 0xB1 (DSDT ERAX layout).
 * Read-only; uses the exported ACPI EC byte accessors.
 */
#include <linux/err.h>
#include <linux/hwmon.h>
#include <linux/init.h>
#include <linux/module.h>
#include <linux/platform_device.h>
#include <linux/types.h>

extern int ec_read(u8 addr, u8 *val);

static unsigned int fan_scale = 100;
module_param(fan_scale, uint, 0444);
MODULE_PARM_DESC(fan_scale, "Multiplier for the raw EC FANS byte (default 100; uncalibrated)");

static umode_t ideapad_ec_is_visible(const void *drvdata,
                                     enum hwmon_sensor_types type,
                                     u32 attr, int channel)
{
    return 0444;
}

static int ideapad_ec_read(struct device *dev, enum hwmon_sensor_types type,
                           u32 attr, int channel, long *val)
{
    u8 v;

    if (type == hwmon_fan && attr == hwmon_fan_input && channel == 0) {
        if (ec_read(0x06, &v))
            return -EIO;
        *val = (long)v * fan_scale;
        return 0;
    }
    if (type == hwmon_temp && attr == hwmon_temp_input) {
        if (ec_read(channel == 0 ? 0xB0 : 0xB1, &v))
            return -EIO;
        *val = (long)v * 1000;
        return 0;
    }
    return -EOPNOTSUPP;
}

static const struct hwmon_ops ideapad_ec_ops = {
    .is_visible = ideapad_ec_is_visible,
    .read = ideapad_ec_read,
};

static const struct hwmon_channel_info *const ideapad_ec_info[] = {
    HWMON_CHANNEL_INFO(fan, HWMON_F_INPUT),
    HWMON_CHANNEL_INFO(temp, HWMON_T_INPUT, HWMON_T_INPUT),
    NULL
};

static const struct hwmon_chip_info ideapad_ec_chip_info = {
    .ops = &ideapad_ec_ops,
    .info = ideapad_ec_info,
};

static struct platform_device *ideapad_ec_pdev;
static struct device *ideapad_ec_hwmon;

static int __init ideapad_ec_init(void)
{
    int err;

    ideapad_ec_pdev = platform_device_register_simple("ideapad-ec-hwmon", -1, NULL, 0);
    if (IS_ERR(ideapad_ec_pdev))
        return PTR_ERR(ideapad_ec_pdev);

    ideapad_ec_hwmon = hwmon_device_register_with_info(&ideapad_ec_pdev->dev,
                                                       "ideapad_ec", NULL,
                                                       &ideapad_ec_chip_info, NULL);
    if (IS_ERR(ideapad_ec_hwmon)) {
        err = PTR_ERR(ideapad_ec_hwmon);
        platform_device_unregister(ideapad_ec_pdev);
        return err;
    }
    return 0;
}

static void __exit ideapad_ec_exit(void)
{
    hwmon_device_unregister(ideapad_ec_hwmon);
    platform_device_unregister(ideapad_ec_pdev);
}

module_init(ideapad_ec_init);
module_exit(ideapad_ec_exit);
MODULE_LICENSE("GPL");
MODULE_DESCRIPTION("IdeaPad 82XM EC fan/temperature hwmon");
MODULE_AUTHOR("Lenovo IdeaPad 82XM Linux project");
