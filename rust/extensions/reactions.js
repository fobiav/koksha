/* koksha-extension
{
  "api": 1,
  "id": "reactions",
  "icon": "🤡",
  "version": "1.0.0",
  "name": {"en": "Reaction to every message", "ru": "Реакция на каждое сообщение", "es": "Reacción a cada mensaje", "pt": "Reação a cada mensagem", "de": "Reaktion auf jede Nachricht", "fr": "Réaction à chaque message", "zh": "给每条消息添加回应", "ja": "全メッセージにリアクション", "tr": "Her iletiye tepki", "uk": "Реакція на кожне повідомлення"},
  "description": {"en": "Puts your emoji on every new message of a person or of everyone.", "ru": "Ставит ваш эмодзи на каждое новое сообщение человека или всех сразу.", "es": "Pone tu emoji en cada mensaje nuevo de una persona o de todos.", "pt": "Coloca seu emoji em cada nova mensagem de uma pessoa ou de todos.", "de": "Setzt dein Emoji auf jede neue Nachricht einer Person oder aller.", "fr": "Met votre emoji sur chaque nouveau message d'une personne ou de tous.", "zh": "在某人或所有人的每条新消息上添加您的表情。", "ja": "特定の人または全員の新しいメッセージに絵文字を付けます。", "tr": "Bir kişinin veya herkesin her yeni iletisine emojinizi koyar.", "uk": "Ставить ваш емодзі на кожне нове повідомлення людини або всіх одразу."},
  "permissions": ["chat.read", "chat.react"],
  "settings": [
    {"key": "emoji", "type": "emoji", "title": {"en": "Reaction", "ru": "Реакция", "es": "Reacción", "pt": "Reação", "de": "Reaktion", "fr": "Réaction", "zh": "回应", "ja": "リアクション", "tr": "Tepki", "uk": "Реакція"}, "default": "🤡"},
    {"key": "who", "type": "person", "title": {"en": "Whose messages", "ru": "Чьи сообщения", "es": "Mensajes de", "pt": "Mensagens de", "de": "Nachrichten von", "fr": "Messages de", "zh": "谁的消息", "ja": "誰のメッセージ", "tr": "Kimin iletileri", "uk": "Чиї повідомлення"}},
    {"key": "chance", "type": "number", "title": {"en": "How often, %", "ru": "Как часто, %", "es": "Frecuencia, %", "pt": "Frequência, %", "de": "Wie oft, %", "fr": "Fréquence, %", "zh": "频率 %", "ja": "頻度 %", "tr": "Sıklık, %", "uk": "Як часто, %"}, "min": 5, "max": 100, "step": 5, "default": 100}
  ]
}
*/

koksha.chat((chat) => {
  chat.on('message', (message) => {
    const { emoji, who, chance } = chat.settings;
    if (message.mine || !emoji) return;
    if (who && message.author.id !== who) return;
    if (Math.random() * 100 < chance) chat.react(message, emoji);
  });
});
