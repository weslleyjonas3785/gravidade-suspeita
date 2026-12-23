// Servidor de salas do jogo: junta os jogadores pelo código e repassa os pacotes entre eles.
import { DurableObject } from "cloudflare:workers";

export default {
	async fetch(req, env) {
		const m = new URL(req.url).pathname.match(/^\/sala\/([A-Z0-9]{6})$/);
		if (!m) return new Response("Servidor de salas no ar", { status: m ? 200 : 404 });
		if (req.headers.get("Upgrade") !== "websocket") return new Response("Use WebSocket", { status: 426 });
		return env.SALA.get(env.SALA.idFromName(m[1])).fetch(req);
	},
};

const MAX = 10;
const TAM_MAX = 256 * 1024;

export class Sala extends DurableObject {
	todos() { return this.ctx.getWebSockets().map((ws) => [ws, ws.deserializeAttachment()]).filter((x) => x[1] && !x[1].fora); }

	async fetch(req) {
		const criar = new URL(req.url).searchParams.get("criar") === "1";
		const [cli, srv] = Object.values(new WebSocketPair());
		this.ctx.acceptWebSocket(srv);
		const atuais = this.todos(), dono = atuais.some((x) => x[1].id === 1);
		let erro = null;
		if (criar && dono) erro = [4409, "codigo em uso"];
		else if (!criar && !dono) erro = [4404, "sala nao existe"];
		else if (atuais.length >= MAX) erro = [4403, "sala cheia"];
		if (erro) { srv.serializeAttachment({ id: 0, fora: true }); srv.close(...erro); return new Response(null, { status: 101, webSocket: cli }); }
		let id = 1;
		while (!criar && (id === 1 || atuais.some((x) => x[1].id === id))) id = 2 + Math.floor(Math.random() * 900000);
		srv.serializeAttachment({ id });
		srv.send(JSON.stringify({ eu: id, outros: atuais.map((x) => x[1].id) }));
		for (const [ws] of atuais) ws.send(JSON.stringify({ entrou: id }));
		return new Response(null, { status: 101, webSocket: cli });
	}

	// Quadro: 4 bytes com o destino (0 = todos, negativo = todos menos um) e os pacotes. O destino é trocado pela origem.
	webSocketMessage(ws, msg) {
		const eu = ws.deserializeAttachment();
		if (typeof msg === "string" || !eu || eu.fora || msg.byteLength < 4 || msg.byteLength > TAM_MAX) return;
		const v = new DataView(msg), alvo = v.getInt32(0, true);
		v.setInt32(0, eu.id, true);
		for (const [o, d] of this.todos()) {
			if (d.id === eu.id || (alvo > 0 && d.id !== alvo) || (alvo < 0 && d.id === -alvo)) continue;
			try { o.send(msg); } catch {}
		}
	}

	sair(ws) {
		const eu = ws.deserializeAttachment();
		if (!eu || eu.fora) return;
		ws.serializeAttachment({ ...eu, fora: true });
		for (const [o] of this.todos()) {
			try { eu.id === 1 ? o.close(4001, "anfitriao saiu") : o.send(JSON.stringify({ saiu: eu.id })); } catch {}
		}
	}
	webSocketClose(ws) { this.sair(ws); }
	webSocketError(ws) { this.sair(ws); }
}
