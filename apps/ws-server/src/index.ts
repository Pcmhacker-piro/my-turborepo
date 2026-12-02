import { WebSocketServer } from "ws";
import { prisma } from "@repo/db";

const server = new WebSocketServer({
  port: 8002,
});

server.on("connection", async (socket) => {
  await prisma.user.create({
    data: {
      email: Math.random().toString(),
      password: Math.random().toString(),
    },
  });

  socket.send("websocket server connection is done");
});
