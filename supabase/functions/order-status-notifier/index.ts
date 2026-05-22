import { createClient } from 'https://esm.sh/@supabase/supabase-js@2'
import { serve } from 'https://deno.land/std@0.168.0/http/server.ts'
import { GoogleAuth } from 'npm:google-auth-library'

type NotifyPayload = {
  order_id?: string
  customer_id?: string
  new_status?: string
}

function statusLabel(status: string): string {
  return status.replaceAll('_', ' ')
}

serve(async (req) => {
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' },
    })
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')
    const supabaseServiceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')
    const firebaseProjectId = Deno.env.get('FIREBASE_PROJECT_ID')
    const firebaseClientEmail = Deno.env.get('FIREBASE_CLIENT_EMAIL')
    const firebasePrivateKeyRaw = Deno.env.get('FIREBASE_PRIVATE_KEY')

    if (!supabaseUrl || !supabaseAnonKey || !supabaseServiceRoleKey) {
      return new Response(JSON.stringify({ error: 'Supabase environment variables are missing' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    if (!firebaseProjectId || !firebaseClientEmail || !firebasePrivateKeyRaw) {
      return new Response(JSON.stringify({ error: 'Firebase service account secrets are missing' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const authHeader = req.headers.get('Authorization') ?? ''
    if (!authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ error: 'Missing auth token' }), {
        status: 401,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const payload = (await req.json()) as NotifyPayload
    const orderId = payload.order_id?.trim()
    const customerId = payload.customer_id?.trim()
    const newStatus = payload.new_status?.trim()

    if (!orderId || !customerId || !newStatus) {
      return new Response(JSON.stringify({ error: 'order_id, customer_id, and new_status are required' }), {
        status: 400,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    })

    const serviceClient = createClient(supabaseUrl, supabaseServiceRoleKey)

    const { data: authData, error: authError } = await userClient.auth.getUser()
    if (authError || !authData.user) {
      return new Response(JSON.stringify({ error: 'Unauthorized caller' }), {
        status: 401,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const callerId = authData.user.id

    const { data: order, error: orderError } = await serviceClient
      .from('orders')
      .select(`
        id,
        customer_id,
        status,
        restaurant_id,
        restaurants!inner(owner_id)
      `)
      .eq('id', orderId)
      .single()

    if (orderError || !order) {
      return new Response(JSON.stringify({ error: 'Order not found' }), {
        status: 404,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const ownerId = (order as any).restaurants?.owner_id
    if (ownerId != null && ownerId !== callerId) {
      return new Response(JSON.stringify({ error: 'Caller is not the owner of this order' }), {
        status: 403,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    if (order.customer_id?.toString() !== customerId) {
      return new Response(JSON.stringify({ error: 'customer_id mismatch' }), {
        status: 400,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const { data: customer, error: customerError } = await serviceClient
      .from('users')
      .select('fcm_token')
      .eq('id', customerId)
      .maybeSingle()

    if (customerError) {
      return new Response(JSON.stringify({ error: 'Could not read customer token' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const token = customer?.fcm_token?.toString().trim()
    if (!token) {
      return new Response(JSON.stringify({ ok: true, skipped: 'No FCM token for customer' }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const title = 'Order update'
    const body = `Your order #${orderId.slice(-6)} is now ${statusLabel(newStatus)}.`

    const firebasePrivateKey = firebasePrivateKeyRaw.replace(/\\n/g, '\n')
    const auth = new GoogleAuth({
      credentials: {
        client_email: firebaseClientEmail,
        private_key: firebasePrivateKey,
      },
      scopes: ['https://www.googleapis.com/auth/firebase.messaging'],
    })
    const accessToken = await auth.getAccessToken()

    if (!accessToken) {
      return new Response(JSON.stringify({ error: 'Could not obtain Firebase access token' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    const fcmResponse = await fetch(
      `https://fcm.googleapis.com/v1/projects/${firebaseProjectId}/messages:send`,
      {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token,
          notification: {
            title,
            body,
          },
          data: {
            type: 'order_status_changed',
            order_id: orderId,
            new_status: newStatus,
          },
          android: {
            priority: 'HIGH',
            notification: {
              channel_id: 'order_updates',
              notification_priority: 'PRIORITY_HIGH',
              tag: `order_${orderId}_${newStatus}`,
            },
          },
          apns: {
            headers: {
              'apns-priority': '10',
            },
            payload: {
              aps: {
                alert: {
                  title,
                  body,
                },
                sound: 'default',
              },
            },
          },
        },
      }),
    },
    )

    const fcmJson = await fcmResponse.json()
    if (!fcmResponse.ok) {
      return new Response(JSON.stringify({ error: 'FCM send failed', details: fcmJson }), {
        status: 502,
        headers: { 'Content-Type': 'application/json' },
      })
    }

    return new Response(JSON.stringify({ ok: true, result: fcmJson }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    })
  } catch (err) {
    return new Response(JSON.stringify({ error: (err as Error).message }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' },
    })
  }
})
