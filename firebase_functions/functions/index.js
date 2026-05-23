const { onRequest } = require("firebase-functions/v2/https");
const admin = require("firebase-admin");
const Stripe = require("stripe");

admin.initializeApp();

exports.createPaymentIntent = onRequest(
  {
    region: "us-central1",
    secrets: ["STRIPE_SECRET_KEY"],
  },
  async (req, res) => {
    try {
      const stripe = new Stripe(process.env.STRIPE_SECRET_KEY);

      if (req.method !== "POST") {
        return res.status(405).json({ error: "Method not allowed" });
      }

      const { amount, currency, bookingId, customerId, cleanerId } = req.body;

      if (!amount || !currency || !bookingId || !customerId || !cleanerId) {
        return res.status(400).json({ error: "Missing required fields" });
      }

      const paymentIntent = await stripe.paymentIntents.create({
        amount,
        currency,
        automatic_payment_methods: {
          enabled: true,
        },
        metadata: {
          bookingId,
          customerId,
          cleanerId,
        },
      });

      return res.status(200).json({
        clientSecret: paymentIntent.client_secret,
        paymentIntentId: paymentIntent.id,
      });
    } catch (error) {
      return res.status(500).json({
        error: error.message,
      });
    }
  }
);