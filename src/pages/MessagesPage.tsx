import React, { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { ImagePlus, Search, Send, X } from 'lucide-react';
import { AppShell, SafeAvatar } from '../components/Layout';
import { useApp } from '../context/AppContext';

export const MessagesPage: React.FC = () => {
  const { conversations, messages, sendMessage, markConversationRead } = useApp();
  const [searchParams] = useSearchParams();
  const convParam = searchParams.get('conv');
  const initialConv = convParam || conversations[0]?.id || '';

  const [selectedConvId, setSelectedConvId] = useState(initialConv);
  const [search, setSearch] = useState('');
  const [draft, setDraft] = useState('');
  const [lightboxImage, setLightboxImage] = useState<string | null>(null);

  useEffect(() => {
    if (convParam) {
      setSelectedConvId(convParam);
      markConversationRead(convParam);
    }
  }, [convParam, markConversationRead]);

  const filteredConversations = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return conversations;
    return conversations.filter(
      (c) =>
        c.participantName.toLowerCase().includes(q) ||
        c.lastMessage.toLowerCase().includes(q),
    );
  }, [conversations, search]);

  const activeConv =
    conversations.find((c) => c.id === selectedConvId) || conversations[0];
  const threadMessages = messages.filter((m) => m.conversationId === activeConv?.id);

  const handleSelectConv = (id: string) => {
    setSelectedConvId(id);
    markConversationRead(id);
  };

  const handleSend = (e: React.FormEvent) => {
    e.preventDefault();
    if (!activeConv || !draft.trim()) return;
    sendMessage(activeConv.id, draft.trim());
    setDraft('');
  };

  const handleUploadImage = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file || !activeConv) return;
    const reader = new FileReader();
    reader.onload = () => {
      if (typeof reader.result === 'string') {
        sendMessage(activeConv.id, 'Attached photo', reader.result);
      }
    };
    reader.readAsDataURL(file);
  };

  return (
    <AppShell title="Messages">
      <div className="grid min-h-[540px] grid-cols-1 overflow-hidden rounded-3xl border border-[#C0C6D6]/60 bg-white lg:grid-cols-12">
        {/* Conversation List */}
        <aside className="border-b border-[#C0C6D6]/50 lg:col-span-4 lg:border-r lg:border-b-0">
          <div className="border-b border-[#C0C6D6]/40 p-4">
            <div className="relative">
              <Search className="pointer-events-none absolute top-3 left-3 h-4 w-4 text-[#727785]" />
              <input
                type="text"
                value={search}
                onChange={(e) => setSearch(e.target.value)}
                placeholder="Search conversations..."
                className="w-full rounded-xl border border-[#C0C6D6] py-2 pr-3 pl-9 text-xs focus:border-[#005AB3] focus:outline-none"
              />
            </div>
          </div>

          <div className="divide-y divide-[#C0C6D6]/30">
            {filteredConversations.map((conv) => {
              const selected = conv.id === activeConv?.id;
              return (
                <button
                  key={conv.id}
                  type="button"
                  onClick={() => handleSelectConv(conv.id)}
                  className={`flex w-full items-center gap-3 p-4 text-left transition-colors ${
                    selected ? 'bg-[#D6E3FF]/45' : 'hover:bg-[#F9F9FE]'
                  }`}
                >
                  <SafeAvatar src={conv.avatarAsset} name={conv.participantName} className="h-11 w-11" />
                  <div className="min-w-0 flex-1">
                    <div className="flex items-center justify-between gap-2">
                      <span className="truncate text-sm font-extrabold text-[#1A1C1F]">
                        {conv.participantName}
                      </span>
                      <span className="shrink-0 text-[10px] text-[#727785]">
                        {conv.lastTimestamp}
                      </span>
                    </div>
                    <p className="truncate text-xs text-[#414754]">{conv.lastMessage}</p>
                  </div>
                  {conv.unreadCount > 0 && (
                    <span className="flex h-5 min-w-5 items-center justify-center rounded-full bg-[#005AB3] px-1.5 text-[10px] font-bold text-white">
                      {conv.unreadCount}
                    </span>
                  )}
                </button>
              );
            })}
          </div>
        </aside>

        {/* Chat Thread */}
        <section className="flex flex-col lg:col-span-8">
          {activeConv ? (
            <>
              <div className="flex items-center gap-3 border-b border-[#C0C6D6]/40 px-5 py-3.5">
                <SafeAvatar
                  src={activeConv.avatarAsset}
                  name={activeConv.participantName}
                  className="h-10 w-10"
                />
                <div>
                  <p className="text-sm font-extrabold text-[#1A1C1F]">
                    {activeConv.participantName}
                  </p>
                  <p className="text-xs text-[#414754]">{activeConv.participantRole}</p>
                </div>
              </div>

              <div className="flex-1 space-y-3 overflow-y-auto bg-[#F9F9FE] p-5">
                {threadMessages.map((msg) => (
                  <div
                    key={msg.id}
                    className={`flex flex-col ${msg.isMe ? 'items-end' : 'items-start'}`}
                  >
                    <div
                      className={`max-w-[78%] rounded-2xl px-4 py-2.5 text-sm shadow-2xs ${
                        msg.isMe
                          ? 'bg-[#005AB3] text-white'
                          : 'border border-[#C0C6D6]/50 bg-white text-[#1A1C1F]'
                      }`}
                    >
                      {msg.imageUrl && (
                        <button
                          type="button"
                          onClick={() => setLightboxImage(msg.imageUrl!)}
                          className="mb-2 block overflow-hidden rounded-xl"
                        >
                          <img
                            src={msg.imageUrl}
                            alt="Chat attachment"
                            className="max-h-48 w-auto object-cover"
                          />
                        </button>
                      )}
                      <p>{msg.text}</p>
                    </div>
                    <span className="mt-1 px-1 text-[10px] text-[#727785]">{msg.timestamp}</span>
                  </div>
                ))}
              </div>

              <form
                onSubmit={handleSend}
                className="flex items-center gap-2 border-t border-[#C0C6D6]/40 bg-white p-3.5"
              >
                <label
                  className="flex h-10 w-10 shrink-0 cursor-pointer items-center justify-center rounded-xl bg-[#F3F3F8] text-[#005AB3] hover:bg-[#D6E3FF]"
                  title="Attach image"
                >
                  <ImagePlus className="h-5 w-5" />
                  <input
                    type="file"
                    accept="image/*"
                    className="hidden"
                    onChange={handleUploadImage}
                  />
                </label>
                <input
                  type="text"
                  value={draft}
                  onChange={(e) => setDraft(e.target.value)}
                  placeholder="Write a message..."
                  className="flex-1 rounded-xl border border-[#C0C6D6] px-3.5 py-2.5 text-sm focus:border-[#005AB3] focus:outline-none"
                />
                <button
                  type="submit"
                  className="flex h-10 w-10 shrink-0 items-center justify-center rounded-xl bg-[#005AB3] text-white hover:bg-[#00468D]"
                  aria-label="Send message"
                >
                  <Send className="h-4 w-4" />
                </button>
              </form>
            </>
          ) : (
            <div className="flex flex-1 items-center justify-center p-8 text-sm text-[#414754]">
              Select a conversation to start chatting.
            </div>
          )}
        </section>
      </div>

      {/* Image Lightbox */}
      {lightboxImage && (
        <div
          className="fixed inset-0 z-50 flex items-center justify-center bg-black/80 p-4"
          onClick={() => setLightboxImage(null)}
        >
          <button
            type="button"
            onClick={() => setLightboxImage(null)}
            className="absolute top-4 right-4 rounded-full bg-white/20 p-2 text-white"
          >
            <X className="h-6 w-6" />
          </button>
          <img
            src={lightboxImage}
            alt="Full attachment preview"
            className="max-h-[85vh] max-w-full rounded-2xl object-contain"
          />
        </div>
      )}
    </AppShell>
  );
};
