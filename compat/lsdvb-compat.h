/*
 * lsdvb-compat.h - Compatibility layer for Linux 6.15+
 *
 * This header provides compatibility macros to allow neumoDVB DVB core
 * (based on Linux 6.5) to compile on Linux 6.15+ kernels.
 */

#ifndef _LSDVB_COMPAT_H
#define _LSDVB_COMPAT_H

#include <linux/version.h>

/*
 * Kernel 6.15 Changes
 */
#if LINUX_VERSION_CODE >= KERNEL_VERSION(6,15,0)

/*
 * Fix 1: Timer API changes
 * del_timer() was renamed to timer_delete()
 */
#ifndef del_timer
#define del_timer(timer) timer_delete(timer)
#endif

#ifndef del_timer_sync
#define del_timer_sync(timer) timer_delete_sync(timer)
#endif

/*
 * Fix 2: dmxdev state enum rename
 * DMXDEV_STATE_SET_PES was removed, use DMXDEV_STATE_SET
 * This is already handled in our dmxdev.h, but define for safety
 */
#ifndef DMXDEV_STATE_SET_PES
#define DMXDEV_STATE_SET_PES DMXDEV_STATE_SET
#endif

/*
 * Fix 3: Section feed API rename
 * stop_section_filtering was renamed to stop_filtering
 * This is a function pointer in struct dmx_section_feed
 * Our headers already have this, but for safety we can add a note
 */

/*
 * Fix 4: Union member rename in dmxdev_filter
 * feed.dmxdev_feed_list -> feed.ts
 * Our dmxdev.h uses dmxdev_feed_list, kernel uses ts
 * This is handled by using our bundled headers instead of kernel's
 */

#endif /* >= 6.15.0 */

/*
 * Universal compatibility defines
 */
#ifndef V4L2_VERSION
#define V4L2_VERSION LINUX_VERSION_CODE
#endif

#endif /* _LSDVB_COMPAT_H */
