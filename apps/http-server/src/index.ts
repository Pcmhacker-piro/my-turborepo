import express from "express";
import { db } from "@repo/db";

const app = express();
app.use(express.json());

app.get("/", (_req, res) => {
  return res.json("i am from express server!");
});

app.post("/signup", async (req, res) => {
  const { email , password } = req.body;
  if (!email   || !password) {
    return res.status(400).json("username and password is required!");
  }

  const user = await db.user.create({
    data: {
      email,
      password,
    },
  });

  return res.json({ message: "user is signed up", id: user.id });
});

const port = process.env.PORT || 3001;
app.listen(port, () => {
  console.log(`HTTP server started on port ${port}`);
});
