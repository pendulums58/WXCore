-- WXK03-003A 夢限　-Ｐ-
-- このカードをルリグデッキに入れる場合、あなたのルリグデッキにはアーツを３枚までしか入れられない
-- 【常】：あなたはキーを好きな枚数場に出すことができる。
-- 【起】《ターン１回》《無》：《コインアイコン》を得る。このゲームの間、あなたの場にある《夢限　-Ｐ-》の基本レベルと基本リミットは、対象の対戦相手のセンタールリグ１体と同じ値になる。このゲームの間にあなたがこの【起】を使用したのが５回目である場合、このルリグを裏返す。
local s,id=GetID()
s.used={}  -- 이 게임에서 【起】를 쓴 횟수(플레이어별)
function s.initial_effect(c)
  local e0=Effect.CreateEffect(c)
  e0:SetType(EFFECT_TYPE_FIELD)
  -- [の間] 【常】 잃으면 룰 처리로 키 1장만 남긴다(FAQ 5·6)
  e0:SetDescription(aux.Ability(id,1))
  e0:SetCode(EFFECT_MULTI_KEY)
  e0:SetRange(LOCATION_LRIG)
  e0:SetTargetRange(1,0)
  c:RegisterEffect(e0)
  local e1=Effect.CreateEffect(c)
  e1:SetType(EFFECT_TYPE_IGNITION)
  e1:SetDescription(aux.Ability(id,2))
  e1:SetRange(LOCATION_LRIG)
  e1:SetCountLimit(1)
  e1:SetEnaCost("{C}")
  e1:SetTarget(function(e,tp,eg,ep,ev,re,r,rp,chk)
    if chk==0 then return true end
    Duel.SelectTarget(tp,nil,tp,0,LOCATION_LRIG,1,1,nil)
  end)
  e1:SetOperation(function(e,tp,eg)
    Duel.AddCoin(tp,1)
    local h=e:GetHandler()
    local oc=Duel.GetFirstTarget()
    if oc and oc:IsRelateToEffect(e) then
      -- [まで] 「このゲームの間」: 처리할 때의 값으로 정한다(FAQ 4). 내 장의 《夢限　-Ｐ-》 모두에(이 카드가 능력을 잃어도 남는다. FAQ 5)
      local lv,lim=oc:GetLevel(),oc:GetLimit()
      for _,v in ipairs{{EFFECT_SET_BASE_LEVEL,lv},{EFFECT_SET_BASE_LIMIT,lim}} do
        local e1=Effect.CreateEffect(h)
        e1:SetType(EFFECT_TYPE_FIELD)
        e1:SetCode(v[1])
        e1:SetTargetRange(LOCATION_LRIG+LOCATION_ASSIST,0)
        e1:SetTarget(function(e,x) return x:GetCode()==id end)
        e1:SetValue(v[2])
        Duel.RegisterEffect(e1,tp)
      end
    end
    s.used[tp]=(s.used[tp] or 0)+1
    if s.used[tp]<5 then return end
    -- 「このルリグを裏返す」: 뒷면 《夢限　-Ｅ-》가 된다. 레벨·리미트는 -E-에 적힌 값(-E- FAQ 2, rule_240419)
    if h:IsLocation(LOCATION_LRIG) then Duel.Flip(h,6380) end
  end)
  c:RegisterEffect(e1)
end
