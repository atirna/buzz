import type { AgentPersona } from "@/shared/api/types";
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
} from "@/shared/ui/alert-dialog";
import { Button } from "@/shared/ui/button";

type PersonaDeleteDialogProps = {
  open: boolean;
  persona: AgentPersona | null;
  /** Number of managed-agent instances backed by this persona. Omit or pass 0 to suppress the instance-count sentence. */
  instanceCount?: number;
  /** Number of teams that will have this persona removed. */
  teamCount?: number;
  onConfirm: (persona: AgentPersona) => void;
  onOpenChange: (open: boolean) => void;
};

/**
 * Confirmation copy for deleting a persona. Pure so the cascade archival
 * disclosure stays unit-testable without a renderer: whenever instances are
 * cascade-deleted, each one's identity is also archived on the relay
 * (NIP-IA), and that durable side effect must be disclosed before the
 * destructive confirm — matching the direct agent-delete dialog.
 */
export function personaDeleteDescription(
  persona: AgentPersona | null,
  instanceCount: number,
  teamCount = 0,
): string {
  if (!persona) {
    return "Delete this agent.";
  }
  const action = persona.isBuiltIn
    ? `Remove ${persona.displayName} from My Agents.`
    : `Delete ${persona.displayName}.`;
  const details: string[] = [];
  if (instanceCount > 0) {
    details.push(
      instanceCount === 1
        ? "Also deletes 1 agent instance and archives its identity on the relay."
        : `Also deletes ${instanceCount} agent instances and archives their identities on the relay.`,
    );
  }
  if (teamCount > 0) {
    details.push(
      teamCount === 1
        ? "Also removes this agent from 1 team."
        : `Also removes this agent from ${teamCount} teams.`,
    );
  }
  return [action, ...details].join(" ");
}

export function PersonaDeleteDialog({
  open,
  persona,
  instanceCount = 0,
  teamCount = 0,
  onConfirm,
  onOpenChange,
}: PersonaDeleteDialogProps) {
  return (
    <AlertDialog onOpenChange={onOpenChange} open={open}>
      <AlertDialogContent>
        <AlertDialogHeader>
          <AlertDialogTitle>
            {persona?.isBuiltIn ? "Remove agent?" : "Delete agent?"}
          </AlertDialogTitle>
          <AlertDialogDescription>
            {personaDeleteDescription(persona, instanceCount, teamCount)}
          </AlertDialogDescription>
        </AlertDialogHeader>
        <AlertDialogFooter>
          <AlertDialogCancel asChild>
            <Button type="button" variant="outline">
              Cancel
            </Button>
          </AlertDialogCancel>
          <AlertDialogAction asChild>
            <Button
              onClick={() => {
                if (persona) {
                  onConfirm(persona);
                }
              }}
              type="button"
              variant="destructive"
            >
              {persona?.isBuiltIn ? "Remove" : "Delete"}
            </Button>
          </AlertDialogAction>
        </AlertDialogFooter>
      </AlertDialogContent>
    </AlertDialog>
  );
}
