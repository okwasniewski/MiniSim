import { describe, test } from '@e2e-dev/desktop';
import { expect } from 'e2e';

describe('onboarding', () => {
  const continueButton = 'Continue';
  const toolingSubtitle = 'iOS Simulators';

  test('welcomes a new user', async ({ app, screen }) => {
    await app.open();

    await expect(screen.getByText('Thanks for downloading the app')).toBeVisible();
    await expect(screen.getByText('Easily open emulators')).toBeVisible();
    await expect(screen.getByText('Copy device name and ID')).toBeVisible();
    await expect(screen.getByText('And more useful utilities')).toBeVisible();
    await expect(screen.getByRole('button', continueButton)).toBeVisible();
  });

  test('continues to the tooling page', async ({ app, screen }) => {
    await app.open();

    await screen.getByRole('button', continueButton).tap();

    await expect(screen.getByText(toolingSubtitle)).toBeVisible();
    await expect(screen.getByText('Android Emulators')).toBeVisible();
    await expect(screen.getByRole('link', 'Go Back')).toBeVisible();
  });

  test('goes back to the welcome page', async ({ app, screen }) => {
    await app.open();
    await screen.getByRole('button', continueButton).tap();
    await screen.getByText(toolingSubtitle).waitFor();

    await screen.getByRole('link', 'Go Back').tap();

    await expect(screen.getByText('Thanks for downloading the app')).toBeVisible();
    await expect(screen.getByText(toolingSubtitle)).toBeHidden();
  });
});
