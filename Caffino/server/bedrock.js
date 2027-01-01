const {
    BedrockRuntimeClient,
    ConverseCommand
} = require('@aws-sdk/client-bedrock-runtime');

const client = new BedrockRuntimeClient({
    region: 'ap-southeast-2',
    maxAttempts: 2
});

const modelId = 'amazon.nova-micro-v1:0';

async function askBrewAI(question, menu) {
    if (typeof question !== 'string' ||
        !question.trim() ||
        question.length > 500) {
        throw new Error('Invalid question');
    }

    const command = new ConverseCommand({
        modelId,

        system: [{
            text: `You are BrewAI, the friendly AI barista
            for Caffino Coffee House in Sri Lanka.

            Recommend drinks and food using this menu:
            ${JSON.stringify(menu)}

            Prices are in Sri Lankan rupees.
            Keep answers short and friendly.
            Do not invent products or prices.
            Only answer café-related questions.`
        }],

        messages: [{
            role: 'user',
            content: [{
                text: question.trim()
            }]
        }],

        inferenceConfig: {
            maxTokens: 200,
            temperature: 0.5,
            topP: 0.9
        }
    });

    const response = await client.send(command, {
        abortSignal: AbortSignal.timeout(20000)
    });

    return response.output.message.content
        .map(part => part.text || '')
        .join('');
}

module.exports = { askBrewAI };