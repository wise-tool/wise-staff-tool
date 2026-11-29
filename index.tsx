/*
 * WISE - Staff Tool — userplugin Vencord (version simple, indépendante de WISE - RS Tool)
 *
 * Clic droit sur un membre :
 *   - « Téléporter dans mon vocal »  → le déplace dans le salon vocal où tu es
 *   - « Renvoyer dans <salon> »       → le renvoie dans le salon où il était avant
 *
 * Nécessite la permission « Déplacer des membres » sur le serveur.
 * Discord ne permet de déplacer que quelqu'un déjà connecté en vocal sur le même serveur.
 *
 * Distribution : GitHub compile une version de Vencord qui contient ce plugin (voir README).
 * Les mises à jour passent par le système de mise à jour de Vencord.
 *
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import { NavContextMenuPatchCallback } from "@api/ContextMenu";
import { migratePluginSettings } from "@api/Settings";
import definePlugin from "@utils/types";
import type { User } from "@vencord/discord-types";
import { ChannelStore, Menu, RestAPI, SelectedChannelStore, showToast, UserStore, VoiceStateStore } from "@webpack/common";

// Le plugin s'appelait "VoiceTeleport" : on garde son état (activé ou non)
migratePluginSettings("WISE - Staff Tool", "VoiceTeleport");

interface MoveRecord {
    guildId: string;
    /** Salon où il était avant que tu le téléportes */
    originChannelId: string;
    /** Dernier salon où tu l'as téléporté */
    movedToChannelId: string;
}

const records = new Map<string, MoveRecord>();

const sleep = (ms: number) => new Promise<void>(r => setTimeout(r, ms));

function channelName(channelId: string) {
    return ChannelStore.getChannel(channelId)?.name ?? "salon inconnu";
}

function errorText(e: any) {
    return e?.body?.message ?? e?.message ?? "erreur inconnue";
}

async function moveMember(guildId: string, userId: string, channelId: string) {
    for (let attempt = 0; ; attempt++) {
        try {
            await RestAPI.patch({
                url: `/guilds/${guildId}/members/${userId}`,
                body: { channel_id: channelId }
            });
            return;
        } catch (e: any) {
            // Limite de requêtes atteinte : on attend le délai demandé par Discord puis on réessaie
            if (e?.status === 429 && attempt < 3) {
                await sleep((e?.body?.retry_after ?? 1) * 1000 + 100);
                continue;
            }
            throw e;
        }
    }
}

async function teleport(user: User, guildId: string, fromChannelId: string, toChannelId: string) {
    const existing = records.get(user.id);
    // S'il est encore dans le salon où tu l'avais mis, on garde son salon d'origine.
    // Sinon, son salon actuel devient le nouveau salon d'origine.
    const originChannelId = existing && existing.guildId === guildId && existing.movedToChannelId === fromChannelId
        ? existing.originChannelId
        : fromChannelId;

    try {
        await moveMember(guildId, user.id, toChannelId);
        records.set(user.id, { guildId, originChannelId, movedToChannelId: toChannelId });
        showToast({ text: `${user.username} téléporté dans ${channelName(toChannelId)}`, variant: "success" });
    } catch (e) {
        showToast({ text: `Impossible de déplacer ${user.username} : ${errorText(e)}`, variant: "critical" });
    }
}

async function sendBack(user: User, record: MoveRecord) {
    try {
        await moveMember(record.guildId, user.id, record.originChannelId);
        records.delete(user.id);
        showToast({ text: `${user.username} renvoyé dans ${channelName(record.originChannelId)}`, variant: "success" });
    } catch (e) {
        showToast({ text: `Impossible de renvoyer ${user.username} : ${errorText(e)}`, variant: "critical" });
    }
}

// ---------------------------------------------------------------- icônes

function StrokeIcon({ height = 24, width = 24, className, children }: { height?: number | string; width?: number | string; className?: string; children: React.ReactNode; }) {
    return (
        <svg className={className} role="img" width={width} height={height} viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth={2} strokeLinecap="round" strokeLinejoin="round">
            {children}
        </svg>
    );
}

const TeleportIcon = (p: { height?: number | string; width?: number | string; className?: string; }) => (
    <StrokeIcon {...p}>
        <path d="M14 4h4a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-4" />
        <path d="M9 16l4-4-4-4" />
        <path d="M13 12H3" />
    </StrokeIcon>
);

const SendBackIcon = (p: { height?: number | string; width?: number | string; className?: string; }) => (
    <StrokeIcon {...p}>
        <path d="M9 14L4 9l5-5" />
        <path d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11" />
    </StrokeIcon>
);

// ---------------------------------------------------------------- menu clic droit

const userContextPatch: NavContextMenuPatchCallback = (children, { user }: { user?: User; }) => {
    if (!user || user.id === UserStore.getCurrentUser()?.id) return;

    const items: React.ReactElement[] = [];

    // --- Téléporter dans mon vocal ---
    const myVoiceChannelId = SelectedChannelStore.getVoiceChannelId();
    const myGuildId = myVoiceChannelId ? ChannelStore.getChannel(myVoiceChannelId)?.guild_id : undefined;

    if (myVoiceChannelId && myGuildId) {
        const theirChannelId = VoiceStateStore.getVoiceState(myGuildId, user.id)?.channelId;
        if (theirChannelId && theirChannelId !== myVoiceChannelId) {
            items.push(
                <Menu.MenuItem
                    id="vc-voiceteleport-here"
                    label="Téléporter dans mon vocal"
                    icon={TeleportIcon}
                    leadingAccessory={{ type: "icon", icon: TeleportIcon }}
                    action={() => teleport(user, myGuildId, theirChannelId, myVoiceChannelId)}
                />
            );
        }
    }

    // --- Renvoyer dans son vocal d'origine ---
    const record = records.get(user.id);
    if (record) {
        const currentChannelId = VoiceStateStore.getVoiceState(record.guildId, user.id)?.channelId;
        if (currentChannelId && currentChannelId !== record.originChannelId && ChannelStore.getChannel(record.originChannelId)) {
            items.push(
                <Menu.MenuItem
                    id="vc-voiceteleport-back"
                    label={`Renvoyer dans ${channelName(record.originChannelId)}`}
                    icon={SendBackIcon}
                    leadingAccessory={{ type: "icon", icon: SendBackIcon }}
                    action={() => sendBack(user, record)}
                />
            );
        }
    }

    // En haut du menu, dans leur propre groupe
    if (items.length) children.unshift(<Menu.MenuGroup>{items}</Menu.MenuGroup>);
};

export default definePlugin({
    name: "WISE - Staff Tool",
    description: "Clic droit sur un membre pour le téléporter dans ton salon vocal, puis le renvoyer dans son salon d'origine.",
    authors: [{ name: "Steven", id: 0n }],
    // Activé d'office à l'installation
    enabledByDefault: true,
    contextMenus: {
        "user-context": userContextPatch
    },
    stop() {
        records.clear();
    }
});
