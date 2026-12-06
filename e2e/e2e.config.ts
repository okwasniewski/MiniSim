import type { E2EConfig } from 'e2e';
import { desktop } from '@e2e-dev/desktop';

export default {
  targets: [
    {
      name: 'macos',
      engine: desktop(),
      app: {
        // Built by `pnpm build:app`.
        appPath: '../build/Build/Products/Debug/MiniSim.app',
        bundleId: 'com.oskarkwasniewski.MiniSim',
        // MiniSim only opens a window during onboarding, and the engine cannot
        // reset UserDefaults, so every launch overrides the stored flag.
        launchArguments: { isOnboardingFinished: 'NO' },
      },
    },
  ],
} satisfies E2EConfig;
