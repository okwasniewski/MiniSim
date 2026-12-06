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
        // The engine cannot reset UserDefaults or reach the status bar menu, so
        // every launch forces onboarding and opens Settings next to it.
        launchArguments: { isOnboardingFinished: 'NO', showSettings: 'YES' },
      },
    },
  ],
} satisfies E2EConfig;
