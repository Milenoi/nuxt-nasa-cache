import type { DeploySucceededEvent } from '@netlify/functions'

// Netlify reports production deploys to GitHub neither as status nor as deployment,
// so this dispatch is the only way the smoke test learns that a deploy went live.
export default {
    async deploySucceeded({ deploy }: DeploySucceededEvent) {
        if (deploy.context !== 'production') return

        const token = Netlify.env.get('GITHUB_DISPATCH_TOKEN')
        if (!token) throw new Error('GITHUB_DISPATCH_TOKEN is not set')

        const response = await fetch(
            'https://api.github.com/repos/Milenoi/nuxt-nasa-cache/actions/workflows/smoke.yml/dispatches',
            {
                method: 'POST',
                headers: {
                    Accept: 'application/vnd.github+json',
                    Authorization: `Bearer ${token}`,
                    'X-GitHub-Api-Version': '2022-11-28'
                },
                body: JSON.stringify({ ref: 'main', inputs: { commit: deploy.commitRef ?? 'unknown' } })
            }
        )
        if (!response.ok) {
            throw new Error(`Smoke test dispatch failed: ${response.status} ${await response.text()}`)
        }
    }
}
