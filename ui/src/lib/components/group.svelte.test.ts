import { expect, it } from 'vitest';
import GroupComponent from './Group.svelte';
import { type Group } from '$lib/api';
import { render } from 'vitest-browser-svelte';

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
