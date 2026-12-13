# The suite runs with the network refused. PostgreSQL connects through its own C library, so it is not affected.
require "socket"

module RefuseNetwork
  Refused = Class.new(StandardError)

  def self.refuse(address)
    raise Refused, "The app tried to reach the network: #{address}"
  end

  module Connect
    def connect(address, *) = RefuseNetwork.refuse(address.inspect)
    def connect_nonblock(address, *, **) = RefuseNetwork.refuse(address.inspect)
  end

  module Open
    def new(host = nil, port = nil, *, **) = RefuseNetwork.refuse("#{host}:#{port}")
    def open(host = nil, port = nil, *, **) = RefuseNetwork.refuse("#{host}:#{port}")
  end

  module Tcp
    def tcp(host, port, *, **) = RefuseNetwork.refuse("#{host}:#{port}")
  end
end

Socket.prepend(RefuseNetwork::Connect)
UDPSocket.prepend(RefuseNetwork::Connect)
Socket.singleton_class.prepend(RefuseNetwork::Tcp)
TCPSocket.singleton_class.prepend(RefuseNetwork::Open)
