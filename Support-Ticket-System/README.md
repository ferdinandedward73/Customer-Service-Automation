# Customer Service Automation Smart Contract

## Overview

This Clarity smart contract provides a comprehensive customer service automation system on the Stacks blockchain. It manages support tickets, agent assignments, service level agreements (SLAs), escalations, and a knowledge base for self-service support.

## Features

### Core Functionality
- **Ticket Management**: Create, assign, update, and close customer support tickets
- **Agent Management**: Register and manage support agents with performance tracking
- **Priority Levels**: Four-tier priority system (Low, Medium, High, Critical)
- **Status Tracking**: Track tickets through their lifecycle (Open, In Progress, Resolved, Closed)
- **SLA Monitoring**: Automatic deadline calculation and breach detection based on priority
- **Rating System**: Customers can rate resolved tickets, with agent performance metrics
- **Escalation Workflow**: Escalate tickets with reasons and resolution tracking
- **Knowledge Base**: Create and maintain self-service articles with usage analytics
- **Response Threading**: Track all communications on a ticket with timestamps

## Contract Constants

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-TICKET-NOT-FOUND (u101)`: Ticket ID does not exist
- `ERR-INVALID-STATUS (u102)`: Invalid status value provided
- `ERR-TICKET-ALREADY-CLOSED (u103)`: Cannot modify closed ticket
- `ERR-AGENT-NOT-FOUND (u104)`: Agent principal not registered
- `ERR-INVALID-PRIORITY (u105)`: Invalid priority value provided
- `ERR-TICKET-ALREADY-ASSIGNED (u106)`: Ticket already has an assigned agent
- `ERR-INVALID-RATING (u107)`: Rating must be between 1 and 5
- `ERR-TICKET-NOT-CLOSED (u108)`: Action requires ticket to be closed
- `ERR-ALREADY-RATED (u109)`: Ticket has already been rated
- `ERR-INVALID-ESCALATION (u110)`: Invalid escalation attempt
- `ERR-TICKET-NOT-ASSIGNED (u111)`: Ticket must be assigned to an agent
- `ERR-NO-RESPONSE-YET (u112)`: No responses recorded for ticket
- `ERR-INVALID-RESPONSE-INDEX (u113)`: Response index out of bounds
- `ERR-INVALID-INPUT (u114)`: Input validation failed

### Status Values
- `STATUS-OPEN (u1)`: Newly created ticket
- `STATUS-IN-PROGRESS (u2)`: Agent actively working on ticket
- `STATUS-RESOLVED (u3)`: Issue resolved, awaiting customer confirmation
- `STATUS-CLOSED (u4)`: Ticket completed and closed

### Priority Levels
- `PRIORITY-LOW (u1)`: Response in 48 hours, resolution in 120 hours
- `PRIORITY-MEDIUM (u2)`: Response in 24 hours, resolution in 72 hours
- `PRIORITY-HIGH (u3)`: Response in 12 hours, resolution in 48 hours
- `PRIORITY-CRITICAL (u4)`: Response in 6 hours, resolution in 24 hours

## Data Structures

### Tickets
Stores all ticket information including customer, assigned agent, title, description, status, priority, timestamps, and rating.

### Agents
Contains agent profiles with ID, name, active status, tickets handled, and performance metrics (average rating, total ratings).

### Ticket Responses
Maintains a conversation thread for each ticket with responder identity, message content, timestamp, and agent/customer flag.

### Escalations
Tracks escalated tickets with escalation reason, timestamp, resolver, and resolution status.

### Knowledge Base
Self-service articles with title, content, category, creator, creation time, views, and helpfulness ratings.

### Ticket SLA
Monitors service level agreements with response and resolution deadlines, first response time, and breach status.

## Public Functions

### Agent Management

#### `register-agent`
```clarity
(register-agent (name (string-ascii 50)))
```
Registers a new support agent. Only contract owner can register agents.

**Parameters:**
- `name`: Agent's display name (1-50 characters)

**Returns:** Agent ID on success

**Access:** Contract owner only

#### `toggle-agent-status`
```clarity
(toggle-agent-status (agent-principal principal))
```
Activates or deactivates an agent account.

**Access:** Contract owner only

### Ticket Operations

#### `create-ticket`
```clarity
(create-ticket (title (string-ascii 100)) (description (string-ascii 500)) (priority uint))
```
Creates a new support ticket with automatic SLA deadline calculation.

**Parameters:**
- `title`: Ticket title (1-100 characters)
- `description`: Detailed description (1-500 characters)
- `priority`: Priority level (1-4)

**Returns:** Ticket ID on success

#### `assign-ticket`
```clarity
(assign-ticket (ticket-id uint) (agent-principal principal))
```
Assigns a ticket to an active agent and changes status to In Progress.

**Access:** Contract owner only

#### `update-ticket-status`
```clarity
(update-ticket-status (ticket-id uint) (new-status uint))
```
Updates ticket status. Automatically records resolution time when status changes to Resolved.

**Access:** Customer, assigned agent, or contract owner

#### `close-ticket`
```clarity
(close-ticket (ticket-id uint))
```
Closes a resolved ticket. Only resolved tickets can be closed.

**Access:** Customer or contract owner

#### `update-ticket-priority`
```clarity
(update-ticket-priority (ticket-id uint) (new-priority uint))
```
Changes ticket priority level.

**Access:** Contract owner or assigned agent

#### `rate-ticket`
```clarity
(rate-ticket (ticket-id uint) (rating uint))
```
Allows customers to rate closed tickets (1-5 scale). Updates agent performance metrics.

**Parameters:**
- `rating`: Integer between 1 and 5

**Access:** Ticket creator only

### Communication

#### `add-ticket-response`
```clarity
(add-ticket-response (ticket-id uint) (message (string-ascii 500)))
```
Adds a response to the ticket conversation thread. Automatically tracks first agent response time for SLA monitoring.

**Parameters:**
- `message`: Response content (1-500 characters)

**Access:** Customer, assigned agent, or contract owner

### Escalation

#### `escalate-ticket`
```clarity
(escalate-ticket (ticket-id uint) (reason (string-ascii 300)))
```
Escalates a ticket to critical priority. Ticket must be assigned to an agent.

**Parameters:**
- `reason`: Escalation justification (1-300 characters)

**Access:** Customer or assigned agent

#### `resolve-escalation`
```clarity
(resolve-escalation (ticket-id uint))
```
Marks an escalation as resolved.

**Access:** Contract owner only

### Knowledge Base

#### `create-knowledge-article`
```clarity
(create-knowledge-article (title (string-ascii 100)) (content (string-ascii 1000)) (category (string-ascii 50)))
```
Creates a new knowledge base article for self-service support.

**Parameters:**
- `title`: Article title (1-100 characters)
- `content`: Article content (1-1000 characters)
- `category`: Category name (1-50 characters)

**Access:** Agents or contract owner

#### `increment-article-views`
```clarity
(increment-article-views (article-id uint))
```
Increments the view counter for an article.

#### `mark-article-helpful`
```clarity
(mark-article-helpful (article-id uint))
```
Increments the helpful counter when users find an article useful.

### SLA Monitoring

#### `check-sla-breach`
```clarity
(check-sla-breach (ticket-id uint))
```
Checks if a ticket has breached its SLA deadline and updates the breach flag.

**Returns:** `true` if breached, `false` otherwise

## Read-Only Functions

- `get-ticket`: Retrieve ticket details by ID
- `get-agent`: Retrieve agent information by principal
- `get-customer-tickets`: List all tickets for a customer
- `get-agent-tickets`: List all tickets assigned to an agent
- `get-ticket-counter`: Get total number of tickets created
- `is-agent`: Check if a principal is a registered agent
- `is-contract-owner`: Check if a principal is the contract owner
- `get-ticket-responses`: Retrieve all responses for a ticket
- `get-escalation`: Get escalation details for a ticket
- `get-knowledge-article`: Retrieve knowledge base article by ID
- `get-ticket-sla`: Get SLA tracking information for a ticket
- `get-knowledge-base-counter`: Get total number of articles created

## Workflow Examples

### Standard Ticket Lifecycle
1. Customer creates ticket with `create-ticket`
2. Owner assigns ticket to agent with `assign-ticket`
3. Agent adds responses with `add-ticket-response`
4. Agent updates status to resolved with `update-ticket-status`
5. Customer closes ticket with `close-ticket`
6. Customer rates service with `rate-ticket`

### Escalation Workflow
1. Customer or agent escalates ticket with `escalate-ticket`
2. Priority automatically changes to Critical
3. Owner reviews and resolves escalation with `resolve-escalation`

### Knowledge Base Usage
1. Agent creates article with `create-knowledge-article`
2. Users view article (tracked by `increment-article-views`)
3. Users mark helpful articles with `mark-article-helpful`

## Access Control

- **Contract Owner**: Full administrative access to all functions
- **Agents**: Can manage assigned tickets, create knowledge articles, and add responses
- **Customers**: Can create tickets, view their own tickets, add responses, close resolved tickets, rate closed tickets, and escalate assigned tickets

## SLA Deadlines

Deadlines are calculated in block heights from ticket creation:

| Priority | Response Time | Resolution Time |
|----------|---------------|-----------------|
| Critical | 6 blocks | 24 blocks |
| High | 12 blocks | 48 blocks |
| Medium | 24 blocks | 72 blocks |
| Low | 48 blocks | 120 blocks |

## Limitations

- Maximum 100 tickets per customer/agent
- Maximum 50 responses per ticket
- String length constraints enforced on all text fields
- Tickets cannot be modified after closure
- Ratings are final and cannot be changed
- Escalations can only be created once per ticket

## Security Considerations

- All state-changing operations include authorization checks
- Input validation on all user-provided data
- Protection against duplicate operations (ratings, escalations, assignments)
- Immutable ticket history after closure
- Agent activity status controls