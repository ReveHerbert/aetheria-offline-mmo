# World of Wizard Gang | Reflex On + Boost

This optional Windows Vulkan patch targets [Godot 4.7.2-stable](https://github.com/godotengine/godot/tree/ed1daf0bf001b61586d9930840f2f1394092c079). It requires a custom Godot executable or Windows export template. Applying the patch to the engine source leaves existing binaries unchanged.

## Build on Windows

Use a clean checkout of the pinned engine revision on a drive with room for an engine build. Follow the [Godot 4.7 Windows build prerequisites](https://docs.godotengine.org/en/4.7/engine_details/development/compiling/compiling_for_windows.html). Use a Developer PowerShell prompt in the engine source root. Substitute the absolute path of the patch in the game repository.

```powershell
$patch = 'X:\path\to\godot-4.7.2-reflex-boost.patch'
if ((git rev-parse HEAD) -ne 'ed1daf0bf001b61586d9930840f2f1394092c079') {
    throw 'Expected Godot 4.7.2-stable'
}
git apply --check --whitespace=error $patch
if ($LASTEXITCODE) { throw 'Patch check failed' }
git apply --whitespace=error $patch
if ($LASTEXITCODE) { throw 'Patch failed' }
scons platform=windows arch=x86_64 target=template_release vulkan=yes d3d12=no
```

In the Windows Desktop export preset, select the newly built release executable in the engine's `bin` folder under **Custom Template → Release**. Export a release build using Vulkan. For a debug export, build `target=template_debug` and set **Custom Template → Debug**. To run directly from source, build `target=editor` and start the game with that binary using `--path <game-directory> --rendering-driver vulkan --verbose`. Use a standalone game window. The patch excludes the editor UI and the separate rendering thread mode.

## Runtime behavior

Enable the following setting under the existing `[rendering]` section of `project.godot`. Restart after changing it. The default when omitted is off.

```ini
[rendering]
driver/nvidia/reflex_boost=true
```

The driver must expose Vulkan 1.2, timeline semaphores, `VK_KHR_present_id` and `VK_NV_low_latency2` revision 2 or newer. The patch enables the device features, creates the first game swapchain with latency support, requests both low latency and Boost, and waits for the driver's timeline signal before Windows input processing. The engine submits simulation, input, left-click, render and presentation markers for that swapchain. It resets the mode and releases the semaphore on resize or shutdown. Boost can increase power use and clock speeds remain under driver control.

The game can check this runtime flag after presentation.

```gdscript
var active := bool(ProjectSettings.get_meta(&"wwg_reflex_boost_active", false))
```

The value becomes true after the first successful paced present. It stays false on stock builds and when the driver or rendering path lacks support. On swapchain recreation, wait for the next successful paced present. This flag confirms the API path ran. Measure end-to-end latency separately.

## Verification

* The patch passed a forward and reverse application check on the pinned sources. The added Vulkan code passed a standalone Clang syntax check against that revision's Vulkan headers using stubs for engine services.
* A separate Windows Vulkan test on a GTX 1650 with driver 576.88 created a three-image FIFO swapchain, enabled both mode flags, completed four marked sleep/wait and present cycles, then disabled both flags and released resources. Explicitly clearing the mode flags avoided a driver fault seen when passing a null reset pointer.
* A complete engine build and in-game validation are still required. Run the custom executable with `--verbose`, check for `NVIDIA Reflex On + Boost completed the first paced present`, resize the window, switch fullscreen, and verify that the flag returns to true. Restart with the setting disabled and verify that the flag stays false. Compare frame timing and input latency on the target GPU before making performance claims.

See the [Khronos extension overview](https://docs.vulkan.org/refpages/latest/refpages/source/VK_NV_low_latency2.html), [sleep requirements](https://docs.vulkan.org/refpages/latest/refpages/source/vkLatencySleepNV.html), [Vulkan presentation and marker specification](https://docs.vulkan.org/spec/latest/chapters/VK_KHR_surface/wsi.html), and [NVIDIA Reflex verification guidance](https://github.com/NVIDIA-RTX/Streamline/blob/main/docs/ProgrammingGuideReflex.md).
