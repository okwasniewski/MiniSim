import { beforeEach, describe, test } from '@e2e-dev/desktop';
import { expect } from 'e2e';

// These tests only read: the app under test shares the real MiniSim defaults.
describe('settings', () => {
  beforeEach(async ({ app, desktop }) => {
    await app.open();
    const settings = await desktop.window({ title: 'Preferences' });
    await settings.activate();
  });

  test('opens on the preferences pane', async ({ screen }) => {
    await expect(screen.getByText('Icon:')).toBeVisible();
    await expect(screen.getByText('Preferred Terminal:')).toBeVisible();
    await expect(screen.getByText('Hotkey:')).toBeVisible();
    await expect(screen.getByRole('button', 'Clear cache')).toBeVisible();
    await expect(screen.getByRole('checkbox', 'Launch at login')).toBeVisible();
  });

  test('shows launch parameters on the devices pane', async ({ screen }) => {
    await screen.getByRole('toolbar').getByRole('button', 'Devices').tap();

    await expect(screen.getByText('Android additional launch parameters')).toBeVisible();
    await expect(screen.getByRole('button', 'Enabled')).toBeVisible();
    await expect(screen.getByRole('button', 'Add New')).toBeVisible();
  });

  test('shows custom commands on the commands pane', async ({ screen }) => {
    await screen.getByRole('toolbar').getByRole('button', 'Commands').tap();

    await expect(screen.getByText('Custom commands')).toBeVisible();
    await expect(screen.getByRole('radio', 'iOS')).toBeVisible();
    await expect(screen.getByRole('radio', 'Android')).toBeVisible();
    await expect(screen.getByRole('button', 'Add new')).toBeVisible();
  });

  test('shows the version on the about pane', async ({ screen }) => {
    await screen.getByRole('toolbar').getByRole('button', 'About').tap();

    await expect(screen.getByText(/^Version: \d+\.\d+\.\d+$/)).toBeVisible();
    await expect(screen.getByRole('button', 'Check for updates')).toBeVisible();
    await expect(screen.getByRole('button', 'Acknowledgements')).toBeVisible();
  });
});
