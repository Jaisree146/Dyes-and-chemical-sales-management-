import { useState, useEffect, useRef } from 'react';

export default function MessagingManager() {
  const [chats, setChats] = useState([]);
  const [selectedChat, setSelectedChat] = useState(null); // { id, name, last_message }
  const [messages, setMessages] = useState([]);
  const [reply, setReply] = useState('');
  const [isLoading, setIsLoading] = useState(true);
  const messagesEndRef = useRef(null);

  const fetchChats = async () => {
    try {
      const resp = await fetch('/api/messages/admin/chats');
      const data = await resp.json();
      setChats(data);
      setIsLoading(false);
    } catch (e) {
      console.error('Fetch Chats Error:', e);
    }
  };

  const fetchMessages = async (userId) => {
    try {
      const resp = await fetch(`/api/messages/customer/${userId}`);
      const data = await resp.json();
      setMessages(data);
      scrollToBottom();
    } catch (e) {
      console.error('Fetch Messages Error:', e);
    }
  };

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  useEffect(() => {
    fetchChats();
    const interval = setInterval(fetchChats, 10000);
    return () => clearInterval(interval);
  }, []);

  useEffect(() => {
    if (selectedChat) {
      fetchMessages(selectedChat.id);
      const interval = setInterval(() => fetchMessages(selectedChat.id), 5000);
      return () => clearInterval(interval);
    }
  }, [selectedChat]);

  const handleSend = async (e) => {
    e.preventDefault();
    if (!reply.trim() || !selectedChat) return;

    try {
      const resp = await fetch('/api/messages', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          sender_id: selectedChat.id,
          content: reply,
          is_from_admin: true
        })
      });

      if (resp.ok) {
        setReply('');
        fetchMessages(selectedChat.id);
      }
    } catch (e) {
      console.error('Send error:', e);
    }
  };

  return (
    <div className="flex h-[70vh] bg-white rounded-xl overflow-hidden shadow-inner border border-gray-100">
      {/* Chats List */}
      <div className="w-80 border-r border-gray-200 bg-gray-50/50 flex flex-col">
        <div className="p-4 border-b border-gray-200 bg-white">
          <h2 className="text-lg font-bold text-gray-800 flex items-center gap-2">
            <span>💬</span> Support Inbox
          </h2>
        </div>
        <div className="flex-1 overflow-y-auto">
          {chats.length === 0 && !isLoading && (
            <div className="p-8 text-center text-gray-500">
              <p className="text-sm">No messages yet.</p>
            </div>
          )}
          {chats.map(chat => (
            <button
              key={chat.id}
              onClick={() => setSelectedChat(chat)}
              className={`w-full p-4 text-left border-b border-gray-100 transition-all ${
                selectedChat?.id === chat.id 
                  ? 'bg-red-50 border-l-4 border-l-red-500 shadow-sm' 
                  : 'hover:bg-gray-100'
              }`}
            >
              <div className="flex justify-between items-center mb-1">
                <span className="font-bold text-gray-800 truncate">{chat.name}</span>
              </div>
              <p className="text-xs text-gray-500 truncate">{chat.last_message}</p>
              <p className="text-[10px] text-gray-400 mt-1">
                {chat.last_time ? new Date(chat.last_time).toLocaleString() : ''}
              </p>
            </button>
          ))}
        </div>
      </div>

      {/* Message History */}
      <div className="flex-1 flex flex-col bg-white">
        {selectedChat ? (
          <>
            <div className="p-4 border-b border-gray-100 flex items-center justify-between">
              <div>
                <h3 className="font-bold text-gray-800">{selectedChat.name}</h3>
                <p className="text-xs text-green-500 flex items-center gap-1">
                  <span className="w-2 h-2 bg-green-500 rounded-full"></span> Online
                </p>
              </div>
            </div>

            <div className="flex-1 overflow-y-auto p-6 space-y-4">
              {messages.map((msg, idx) => (
                <div 
                  key={idx}
                  className={`flex ${msg.is_from_admin ? 'justify-end' : 'justify-start'}`}
                >
                  <div className={`max-w-[70%] p-3 rounded-2xl shadow-sm ${
                    msg.is_from_admin 
                      ? 'bg-red-500 text-white rounded-tr-none' 
                      : 'bg-gray-100 text-gray-800 rounded-tl-none'
                  }`}>
                    <p className="text-sm">{msg.content}</p>
                    <p className={`text-[10px] mt-1 ${msg.is_from_admin ? 'text-red-100' : 'text-gray-400'}`}>
                      {msg.created_at ? new Date(msg.created_at).toLocaleTimeString() : ''}
                    </p>
                  </div>
                </div>
              ))}
              <div ref={messagesEndRef} />
            </div>

            <form onSubmit={handleSend} className="p-4 border-t border-gray-100 flex gap-2">
              <input
                type="text"
                value={reply}
                onChange={(e) => setReply(e.target.value)}
                placeholder="Type your response..."
                className="flex-1 px-4 py-2 bg-gray-50 rounded-lg border border-gray-200 focus:outline-none focus:ring-2 focus:ring-red-500"
              />
              <button 
                type="submit"
                className="px-6 py-2 bg-red-600 text-white font-bold rounded-lg hover:bg-red-700 transition-colors shadow-lg shadow-red-200"
              >
                Send
              </button>
            </form>
          </>
        ) : (
          <div className="flex-1 flex flex-col items-center justify-center text-gray-400">
            <span className="text-6xl mb-4">📧</span>
            <p className="text-lg">Select a customer to start chatting</p>
          </div>
        )}
      </div>
    </div>
  );
}
