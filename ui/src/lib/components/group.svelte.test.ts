import { expect, it, vi } from 'vitest';
import GroupComponent from './Group.svelte';
import { type Group } from '#lib/api.ts';
import { render } from 'vitest-browser-svelte';

vi.mock('$app/env/public', () => ({
	PUBLIC_API_BASE_URL: 'http://localhost:9000/api'
}));

it('should show services of group', async () => {
	// given
	const group: Group = {
		name: 'some-group',
		services: [
			{
				name: 'some-service',
				environments: []
			},
			{
				name: 'some-other-service',
				environments: []
			},
			{
				name: 'some-third-service',
				environments: []
			}
		]
	};

	// when
	const { container } = await render(GroupComponent, {
		group
	});

	// then
	const gateServices = container.querySelectorAll('.gate-service');
	expect(gateServices.length).toEqual(3);
});
